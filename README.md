# table

Tables with lines and colours for the terminal. It is a package for
[Neuphoria](https://github.com/cklester/neuphoria).

```sh
neupkg add cklester/table
```

This also gets the packages it needs, [ansi](https://github.com/cklester/ansi) and
[csv](https://github.com/cklester/csv). `neupkg` comes with Neuphoria from the first
release after 1.0.0-alpha.2.

```euphoria
include table/table.e

table:show({{"item", "price"}, {"tea", 2.5}, {"茶", 13}})
```

```
┌──────┬───────┐
│ item │ price │
├──────┼───────┤
│ tea  │   2.5 │
│ 茶   │    13 │
└──────┴───────┘
```

| Function | What it does |
|---|---|
| `show(rows, options)` | shows a table on the screen |
| `text(rows, options)` | gives it as text |
| `show_file(name, options, separator)` | shows a CSV file; 1 if it worked, or 0 if the file cannot be read |

`rows` is a list of rows, and the first one has the names of the columns. It can also be
a list of maps, such as `csv:read_maps()` gives: then the keys are the names. A field is
text or a number. Text can have several lines.

The options are a map, and all of them can be left out:

| Option | What it does |
|---|---|
| `"border"` | `"line"`, `"round"`, `"ascii"` or `"none"` |
| `"header"` | 0 if there are no names above the columns |
| `"align"` | a letter for each column: `"lrc"` is left, right, centre. A space, or no letter, puts numbers right and text left |
| `"max"` | the most that a column can be wide. Longer text is cut and ends with … |
| `"styles"` | a style for each column, in the words of ansi: `{"cyan", "bold green"}` |
| `"header_style"` | the style of the names: `"bold"`, if you do not say otherwise |
| `"border_style"` | the style of the lines: `"gray"`, if you do not say otherwise |

```euphoria
table:show(rows, {"border" => "round", "max" => 30, "styles" => {"", "green"}})
```

If the output goes to a file or another program, there are no colours, only the lines.

See it in use: [view_csv](https://github.com/cklester/view_csv) shows a CSV file as a table in the
terminal.

To run the tests: `neupkg install`, then `neu tests/t_table.neu`

MIT licence.
