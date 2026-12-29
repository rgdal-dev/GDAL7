# Which GDAL this GDAL7 carries or uses

**Discussion draft: names and contents may change.** GDAL7 can hold its
own copy of GDAL (vendored) or use one installed on the system
(adaptive). This reports which, by looking at the code that is loaded,
together with what another package would need to know to share it.

## Usage

``` r
gdal7_config()
```

## Value

A named list:

- `mode`: `"vendored"`, `"adaptive"`, or `NA` if it cannot be told

- `library`: the file GDAL's code was loaded from

- `gdal_build`, `gdal_runtime`: GDAL's version when GDAL7 was compiled,
  and now

- `proj_runtime`: PROJ's version now

- `gdal_data`: the `GDAL_DATA` option, or `NA` if GDAL uses its default

- `proj_data`: the folders PROJ searches

- `drivers`: how many drivers are registered

- `c_api_version`: the version of the C interface for other packages

- `c_api_offered`, `c_api_available`: how many GDAL functions that
  interface covers, and how many of them this build provides

## Details

With an adaptive build GDAL can be upgraded after GDAL7 was compiled.
When `gdal_build` and `gdal_runtime` differ,
[`gdal7_capabilities()`](https://rgdal-dev.github.io/GDAL7/reference/gdal7_capabilities.md)
and the `c_api_available` count still describe the build.

## Examples

``` r
str(gdal7_config())
#> List of 11
#>  $ mode           : chr "adaptive"
#>  $ library        : chr "/usr/lib/x86_64-linux-gnu/libgdal.so.38"
#>  $ gdal_build     : chr "3.12.2"
#>  $ gdal_runtime   : chr "3.12.2"
#>  $ proj_runtime   : chr "9.7.1"
#>  $ gdal_data      : chr NA
#>  $ proj_data      : chr [1:2] "/home/runner/.local/share/proj" "/usr/share/proj"
#>  $ drivers        : int 210
#>  $ c_api_version  : int 0
#>  $ c_api_offered  : int 1260
#>  $ c_api_available: int 1244
```
