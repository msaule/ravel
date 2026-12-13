# Stage a plot export

Stage a plot export

## Usage

``` r
ravel_stage_plot_export(plot, path, width = 7, height = 5)
```

## Arguments

- plot:

  A ggplot object.

- path:

  Project-relative or absolute output path, with png or pdf extension.

- width, height:

  Output dimensions in inches.

## Value

An approval-gated file action with stale-file detection.
