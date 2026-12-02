# Animator

A browser drawing program from my CS 61A final project. You write a small Gleam-like program, and the page runs it and draws the result on a canvas, one stroke at a time.

The app is an interpreter for that language, written in [Gleam](https://gleam.run/) and compiled to JavaScript. The editor is on the left. The animation is on the right.

## Using it

Open the site, or serve this folder locally. The page loads `app.mjs` as a module, so opening `index.html` as a file usually fails. From this directory:

```bash
python -m http.server 8000
```

Then visit `http://localhost:8000`. On GitHub, Pages can serve the repository root. `index.html`, `app.mjs`, and `animator.css` are the whole site.

The menu starts with eight drawings: a fan, a square spiral, string art, a tree, and the four fractals below. **New drawing…** asks for a name and starts you from a single line. Drawings are stored in the browser’s `localStorage`, so they are still there after you close the tab. Choosing a name that already exists opens that drawing.

Two sliders sit under the canvas:

- **Shape** runs from 0 to 100. `draw` receives it as `shape_slider`. For an ordinary drawing it is just an integer you can use, for example to add more turns to the spiral. For a fractal it chooses the last generation, up to a cap so the picture stays drawable.
- **Speed** runs from −2 to 2. Positive plays forward, `0` pauses, and negative plays backward. A finished drawing holds its last frame.

Editing the program replays it from the start at the current speed. If the program fails, a message appears between the canvas and the sliders and the last good frame stays frozen. Opening a saved drawing that does not run shows the code and the error on an empty canvas.

The code column can be collapsed. **Built-ins** lists the values and functions the language provides. While a fractal drawing is open, a banner above that list shows the generation the shape slider is asking for and links to the curve’s Wikipedia page.

## The drawing language

A drawing is a function named `draw` that returns a list of paths:

```gleam
fn draw(shape_slider: Int) -> List(Path) {
  [Path(Line(Point(-200, 0), Point(200, 0)), 0, 20, 3)]
}
```

The canvas is a 1000-by-1000 box centered on the origin. `x` and `y` run from −500 to 500, and `y` grows downward. Times are in tenths of a second: the line above is drawn from time 0 to time 2. A path whose end is at or before its start appears all at once.

You can define more functions, use `let` and `case`, and call `list.map`, `list.filter`, `list.append`, `list.length`, and `list.flatten`. Arithmetic, comparisons, `&&`, `||`, `==`, `abs`, and `random` are built in. `Point`, `Line`, and `Path` are the ordinary shapes. Integers you write may be treated as floating-point numbers once a path is drawn.

## Fractals

A fractal is one value inside a `Path`. The player turns that value into the stages of its construction. Each generation is drawn in its own color, then held for two seconds before the next generation replaces it. The speed slider speeds the pause as well as the stroke. Forward playback builds the curve. Reverse playback takes the latest generation off first. The last generation stays on screen.

| Constructor | Curve | What the shape slider sets | Cap |
| --- | --- | --- | --- |
| `Koch(center, radius)` | Koch snowflake, with the usual outward 60° bump | generations | 5 |
| `Dragon(origin, size)` | the curve from repeatedly folding a strip of paper | folds | 12 |
| `Hilbert(origin, size)` | the space-filling curve through a square | order | 5 |
| `Sierpinski(center, radius)` | the triangle gasket, as the outlines introduced so far | generations | 5 |

```gleam
fn draw(shape_slider: Int) -> List(Path) {
  [Path(Koch(Point(0, 0), 320), 0, 60, 2)]
}
```

`fractal.gleam` is the readable source of those four constructions. The running page does not load that file. The same code is already compiled into `app.mjs`.

## License

[MIT](LICENSE). Copyright (c) 2026 Jay Gleeson.
