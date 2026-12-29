# A C interface for other packages

Status: discussion draft, December 2026. Nothing here is a commitment, and
nothing else in GDAL7 depends on it.

## The idea

Several R packages each link GDAL: sf, terra, gdalraster, vapour and GDAL7.
When they load different copies of it, each has its own drivers, configuration,
`/vsimem/` files and open datasets. GDAL7 could link GDAL once and offer GDAL's
C functions to the others, which would then not link it at all.

R supports this directly. GDAL7 calls `R_RegisterCCallable()` for each function
when it loads, and a client looks them up with `R_GetCCallable()`.

## Where the functions come from

`data-raw/refresh_c_api.R` keeps a function when GDAL's public headers declare
it and GDAL's SWIG files name it. A short list adds what those files miss. The
result is `data-raw/gdal-c-api.csv`: 1,260 functions, each with the release it
first appeared in, starting from GDAL 3.10.

`data-raw/generate_c_api.R` turns that into two files, as part of
`orchestrate.R`, so the `regenerate` job covers them:

- `src/GDAL7_c_api.cpp` registers the functions.
- `inst/include/gdal7_api.h` is what a client includes.

Neither spells out a signature. Both take the type from GDAL's headers with
`decltype`. A client writes ordinary calls:

```cpp
#include <gdal7_api.h>
GDALDatasetH ds = gdal7api::GDALOpen(path, GA_ReadOnly);
```

`inst/examples/c-interface-client` is a complete client package.

## Vendored or adaptive

GDAL7 can contain its own GDAL (vendored) or use an installed one (adaptive).
A client is the same in both cases. `gdal7_config()` reports which it is, the
GDAL version at build and at run time, the data paths, and how much of the
interface this GDAL provides.

The mode comes from looking at which file GDAL's code was loaded from, not from
what `configure` was asked for. During testing, a build meant to use a static
GDAL linked a shared one instead, because `-lgdal` was found on an earlier `-L`
path. Nothing failed, and only the loaded code showed it. Naming `libgdal.a` by
its full path in `PKG_LIBS` avoids that.

This draft adds no way to bundle GDAL's source. A vendored build here means
pointing `PKG_LIBS` at a static library, which is what the Windows build does.

## What was checked

On Linux with GDAL 3.13.4, one compiled client gave identical results against
an adaptive GDAL7 and a vendored one: 300,000 points and 60,000 polygons read
through Arrow, and a coordinate transformation. The client has no libgdal
dependency. GDAL7's tests have no failures in either mode, with 17 skips when
adaptive and 45 when vendored. The generated code also compiles
against GDAL 3.10 and 3.12, and every function it names is in those libraries.

The vendored build had 13 drivers and still used shared PROJ and SQLite.

## Questions

1. **Should GDAL7 take this role?** The alternative is a smaller package that
   holds only GDAL and this interface, with GDAL7 as its first client. That
   would spare sf and gdalraster a dependency on S7.
2. **What is promised?** The interface version is 0 for now. A function's C
   signature is GDAL's to change, and a client compiled against one GDAL can
   run with another. Is a check at load time enough, or should GDAL7 refuse a
   different minor version?
3. **Whose headers?** A client still needs GDAL's headers to compile. An
   adaptive build can use the system's, but a vendored one would have to
   install its own under `inst/include`.
4. **Who may change shared state?** Error handlers, configuration options and
   the block cache would be shared by every client. Functions that shut GDAL
   down are already left out.
5. **What about C++?** sf uses GDAL's C++ classes, which cannot cross this
   interface. sf would need to move to the C functions or to Arrow first.
   gdalraster is much closer.
6. **Is GDAL 3.10 too high a floor** for the packages that would use it?
