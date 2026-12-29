# GDAL's C and C++ interfaces, and what SWIG does

GDAL is written in C++, with a layer of plain C functions on top. An R
package can call either. Which one it calls matters more than the
language the package itself is written in, because it decides how
tightly the package is tied to one build of GDAL.

This article explains the two interfaces, what sf and gdalraster use,
what SWIG does, and how GDAL7 uses SWIG’s files without running SWIG.

## Two ways into the same library

Here is one step, reading the next feature of a layer, through each
interface:

``` cpp
poLayer->GetNextFeature();       // C++: a method of an OGRLayer object
OGR_L_GetNextFeature(hLayer);    // C: a function given an opaque handle
```

Both run the same code inside GDAL. They differ in what the caller has
to know.

**C++** gives you GDAL’s real classes, with their methods and automatic
clean-up. Your compiled code then depends on how those classes are laid
out in memory, and that can change between GDAL releases and between
compilers. It has to be built against headers that match the library
closely, and rebuilt when GDAL moves to a new release.

**C** gives you named functions, and handles you cannot see inside. It
is wordier, and you release things yourself. But a function is only a
name and an address, and GDAL keeps this layer much more stable.

The difference also decides what packages can share. R lets one package
hand another a table of C functions, with `R_RegisterCCallable()` and
`R_GetCCallable()`. It has nothing comparable for C++ classes.

## What sf and gdalraster do

Both packages are written in C++. They use GDAL differently.

**sf** reads and writes vector data with GDAL’s C++ classes. It opens a
file with a C function, `GDALOpenEx()`, and then treats the result as a
C++ `GDALDataset`. From there it loops over `OGRFeature` objects and
builds its geometries through GDAL’s geometry classes. It also has a
newer route that reads a layer as an Arrow stream, and its wrappers for
the GDAL utilities mostly use C handles.

**gdalraster** has C++ classes of its own, such as `GDALRaster` and
`GDALVector`. Those hold GDAL’s C handles and call C functions such as
`GDALRasterIO()` and `OGR_L_GetNextFeature()`. It reaches for GDAL’s own
classes in only a few places.

A search of both source trees in December 2026 found about 225
references to GDAL’s C++ classes in sf, and about 30 in gdalraster. So
“written in C++” and “uses GDAL’s C++ classes” are separate questions,
and only the second ties a package to GDAL’s class layouts.

GDAL7 is like gdalraster in this respect. Its compiled code is C++,
through cpp11, and it calls only GDAL’s C functions.

## What SWIG does

[SWIG](https://www.swig.org) is a code generator. It takes no part when
GDAL runs. GDAL’s developers write interface files, in
[`swig/include`](https://github.com/OSGeo/gdal/tree/master/swig/include),
that describe the classes they want Python, Java and C# to have. Each
method has a small body that calls a C function. This one is from
`Dataset.i`:

    int GetLayerCount() {
      return GDALDatasetGetLayerCount(self);
    }

SWIG reads that and writes the glue code for each language. In Python
the result is `ds.GetLayerCount()`. It looks like the method of GDAL’s
C++ class, but it is a new class with the same shape, built on top of
the C function.

The interface files are useful beyond SWIG. They are a list, maintained
by GDAL, of what is worth exposing to other languages and which C
function does each job.

## What GDAL7 does with the same files

GDAL7 does not run SWIG. A parser written in R reads the interface files
into a model of the API, which is stored in the package as
`inst/api/gdal-api.json`. Generators then write cpp11 and S7 code from
the model. For the method above they write a C++ function:

``` cpp
[[cpp11::register]]
int GDAL7_dataset_get_layer_count(SEXP xp) {
    GDALDatasetH h = get_dataset_handle(xp);
    return GDALDatasetGetLayerCount(h);
}
```

and a property of the S7 class:

``` r

layer_count = S7::new_property(
  S7::class_integer,
  getter = function(self) GDAL7_dataset_get_layer_count(self@.ptr)
)
```

which is what you use from R:

``` r

library(GDAL7)
ds <- gdal_open(system.file("extdata/test.gpkg", package = "GDAL7"))
ds@layer_count
#> [1] 1
```

A method that takes no arguments and only reports something becomes a
property, as here. Most others become generic functions.

Generated code covers the dataset class, the class it inherits from, and
GDAL’s constants. Bands, layers, multidimensional arrays and warping are
written by hand, often because one R call should do the work of many C
calls. Reading a layer is the clearest case:
[`read_vector()`](https://rgdal-dev.github.io/GDAL7/reference/read_vector.md)
asks GDAL for an Arrow stream, so whole batches of features cross into R
at once instead of one feature at a time.

## Further

- [Multidimensional
  arrays](https://rgdal-dev.github.io/GDAL7/articles/multidim.md), an
  article on one of the hand-written parts.
- The reasoning behind GDAL7’s approach, in
  [`data-raw/GDAL7-rationale.md`](https://github.com/rgdal-dev/GDAL7/blob/main/data-raw/GDAL7-rationale.md).
- GDAL’s documentation of its [C
  interfaces](https://gdal.org/en/latest/api/index.html).
