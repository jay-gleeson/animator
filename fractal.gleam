//// The four fractal shapes, as a list of construction stages.
////
//// Stage 0 is the first figure. Each later stage is the whole figure at that
//// generation, so the player can show one generation at a time. Coordinates
//// match the canvas: y grows downward.

import gleam/float
import gleam/int
import gleam/list
import shape.{type Point, Point}

// Highest generation the shape slider can ask for. Past these, the strokes get
// too fine to be worth the work of redrawing them every frame.
pub const koch_cap = 5

pub const dragon_cap = 12

pub const hilbert_cap = 5

pub const sierpinski_cap = 5

/// Map the shape slider, in 0..100, onto a generation in 0..cap.
pub fn generation(slider: Int, cap: Int) -> Int {
  int.clamp(slider, 0, 100) * cap / 100
}

/// One polyline per generation, closed, bumps outward.
pub fn koch(center: Point, radius: Float, order: Int) -> List(List(List(Point))) {
  use g <- list.map(generations(order))
  [snowflake(center, radius, g)]
}

/// One polyline per fold. The curve is scaled to fit in a square of side `size`
/// centred on `origin`.
pub fn dragon(origin: Point, size: Float, order: Int) -> List(List(List(Point))) {
  use g <- list.map(generations(order))
  [fit(dragon_points(g), origin, size)]
}

/// One polyline per order. Generation 0 is the first U, mathematical order 1.
pub fn hilbert(origin: Point, size: Float, order: Int) -> List(List(List(Point))) {
  use g <- list.map(generations(order))
  [hilbert_points(origin, size, g + 1)]
}

/// One list of triangle outlines per generation. Generation g includes every
/// triangle introduced up to that generation.
pub fn sierpinski(
  center: Point,
  radius: Float,
  order: Int,
) -> List(List(List(Point))) {
  let #(a, b, c) = triangle(center, radius)
  use g <- list.map(generations(order))
  gasket(a, b, c, g)
}

// 0, 1, ..., order. An order below 0 is treated as no generations.
fn generations(order: Int) -> List(Int) {
  case order < 0 {
    True -> []
    False ->
      list.reverse(int.range(from: 0, to: order + 1, with: [], run: list.prepend))
  }
}

// ── Koch ─────────────────────────────────────────────────────────────────────

fn snowflake(center: Point, radius: Float, order: Int) -> List(Point) {
  let #(a, b, c) = triangle(center, radius)
  list.flatten([
    koch_side(a, b, order),
    koch_side(b, c, order),
    koch_side(c, a, order),
    [a],
  ])
}

// Points of one side, including its start and not its end.
fn koch_side(a: Point, b: Point, order: Int) -> List(Point) {
  case order <= 0 {
    True -> [a]
    False -> {
      let p1 = lerp(a, b, 1.0 /. 3.0)
      let p3 = lerp(a, b, 2.0 /. 3.0)
      let peak = add(p1, rot60(sub(p3, p1)))
      list.flatten([
        koch_side(a, p1, order - 1),
        koch_side(p1, peak, order - 1),
        koch_side(peak, p3, order - 1),
        koch_side(p3, b, order - 1),
      ])
    }
  }
}

// Visual counterclockwise rotation by 60 degrees. On a clockwise triangle this
// points the bump outward.
fn rot60(v: Point) -> Point {
  let c = 0.5
  let s = 0.8660254037844386
  Point(v.x *. c +. v.y *. s, v.x *. -1.0 *. s +. v.y *. c)
}

// Pointing up: top, then the two base vertices, clockwise on the screen.
fn triangle(center: Point, radius: Float) -> #(Point, Point, Point) {
  let r3 = 0.8660254037844386
  #(
    Point(center.x, center.y -. radius),
    Point(center.x +. radius *. r3, center.y +. radius *. 0.5),
    Point(center.x -. radius *. r3, center.y +. radius *. 0.5),
  )
}

// ── Dragon ───────────────────────────────────────────────────────────────────

fn dragon_points(order: Int) -> List(Point) {
  dragon_walk(pow2(order), 0, 0.0, 0.0, 0, [Point(0.0, 0.0)])
}

// `left` segments still to draw. Heading 0 is +x, and increasing it turns
// visually counterclockwise (towards -y).
fn dragon_walk(
  left: Int,
  heading: Int,
  x: Float,
  y: Float,
  step_index: Int,
  acc: List(Point),
) -> List(Point) {
  case left <= 0 {
    True -> list.reverse(acc)
    False -> {
      let #(nx, ny) = step(x, y, heading)
      let next = wrap4(heading + paper_turn(step_index + 1))
      dragon_walk(left - 1, next, nx, ny, step_index + 1, [
        Point(nx, ny),
        ..acc
      ])
    }
  }
}

// The paper-folding turn before segment (i + 1), i starting at 0. Divide out
// factors of two; a remainder of 1 mod 4 folds one way, 3 the other.
fn paper_turn(i: Int) -> Int {
  case odd_part(i) % 4 == 1 {
    True -> 1
    False -> -1
  }
}

fn odd_part(n: Int) -> Int {
  case n % 2 == 0 {
    True -> odd_part(n / 2)
    False -> n
  }
}

fn step(x: Float, y: Float, heading: Int) -> #(Float, Float) {
  case wrap4(heading) {
    0 -> #(x +. 1.0, y)
    1 -> #(x, y -. 1.0)
    2 -> #(x -. 1.0, y)
    _ -> #(x, y +. 1.0)
  }
}

fn wrap4(h: Int) -> Int {
  let h = h % 4
  case h < 0 {
    True -> h + 4
    False -> h
  }
}

fn pow2(n: Int) -> Int {
  case n <= 0 {
    True -> 1
    False -> pow2(n - 1) * 2
  }
}

fn fit(points: List(Point), center: Point, size: Float) -> List(Point) {
  case points {
    [] -> []
    [first, ..rest] -> {
      let #(x0, y0, x1, y1) =
        list.fold(rest, #(first.x, first.y, first.x, first.y), fn(acc, p) {
          let #(ax, ay, bx, by) = acc
          #(
            float.min(ax, p.x),
            float.min(ay, p.y),
            float.max(bx, p.x),
            float.max(by, p.y),
          )
        })
      let span = float.max(x1 -. x0, y1 -. y0)
      let scale = case span <=. 0.0 {
        True -> 1.0
        False -> float.absolute_value(size) /. span
      }
      let mx = { x0 +. x1 } /. 2.0
      let my = { y0 +. y1 } /. 2.0
      list.map(points, fn(p) {
        Point(center.x +. { p.x -. mx } *. scale, center.y +. { p.y -. my } *. scale)
      })
    }
  }
}

// ── Hilbert ──────────────────────────────────────────────────────────────────

fn hilbert_points(origin: Point, size: Float, order: Int) -> List(Point) {
  let x0 = origin.x -. size /. 2.0
  let y0 = origin.y -. size /. 2.0
  hilbert_loop(order, x0, y0, size, 0.0, 0.0, size)
}

fn hilbert_loop(
  order: Int,
  x: Float,
  y: Float,
  dx: Float,
  dy: Float,
  ex: Float,
  ey: Float,
) -> List(Point) {
  case order <= 0 {
    True -> [Point(x +. { dx +. ex } /. 2.0, y +. { dy +. ey } /. 2.0)]
    False -> {
      let h = 0.5
      list.flatten([
        hilbert_loop(order - 1, x, y, ex *. h, ey *. h, dx *. h, dy *. h),
        hilbert_loop(
          order - 1,
          x +. dx *. h,
          y +. dy *. h,
          dx *. h,
          dy *. h,
          ex *. h,
          ey *. h,
        ),
        hilbert_loop(
          order - 1,
          x +. dx *. h +. ex *. h,
          y +. dy *. h +. ey *. h,
          dx *. h,
          dy *. h,
          ex *. h,
          ey *. h,
        ),
        hilbert_loop(
          order - 1,
          x +. dx *. h +. ex,
          y +. dy *. h +. ey,
          ex *. -1.0 *. h,
          ey *. -1.0 *. h,
          dx *. -1.0 *. h,
          dy *. -1.0 *. h,
        ),
      ])
    }
  }
}

// ── Sierpinski ───────────────────────────────────────────────────────────────

fn gasket(a: Point, b: Point, c: Point, order: Int) -> List(List(Point)) {
  let outline = [[a, b, c, a]]
  case order <= 0 {
    True -> outline
    False -> {
      let ab = mid(a, b)
      let bc = mid(b, c)
      let ca = mid(c, a)
      list.flatten([
        outline,
        gasket(a, ab, ca, order - 1),
        gasket(ab, b, bc, order - 1),
        gasket(ca, bc, c, order - 1),
      ])
    }
  }
}

fn mid(a: Point, b: Point) -> Point {
  Point({ a.x +. b.x } /. 2.0, { a.y +. b.y } /. 2.0)
}

fn lerp(a: Point, b: Point, t: Float) -> Point {
  Point(a.x +. { b.x -. a.x } *. t, a.y +. { b.y -. a.y } *. t)
}

fn add(a: Point, b: Point) -> Point {
  Point(a.x +. b.x, a.y +. b.y)
}

fn sub(a: Point, b: Point) -> Point {
  Point(a.x -. b.x, a.y -. b.y)
}
