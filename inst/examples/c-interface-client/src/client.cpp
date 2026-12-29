#include <gdal7_api.h>

#define R_NO_REMAP
#include <Rinternals.h>

namespace gdal = gdal7api;

static const char* text(SEXP x) { return CHAR(STRING_ELT(x, 0)); }

static GDALDatasetH open_vector(SEXP dsn) {
    GDALDatasetH ds = gdal::GDALOpenEx(text(dsn), GDAL_OF_VECTOR | GDAL_OF_READONLY,
                                       nullptr, nullptr, nullptr);
    if (!ds) Rf_error("cannot open %s", text(dsn));
    return ds;
}

static OGRSpatialReferenceH make_crs(SEXP definition) {
    OGRSpatialReferenceH srs = gdal::OSRNewSpatialReference(nullptr);
    if (gdal::OSRSetFromUserInput(srs, text(definition)) != OGRERR_NONE) {
        gdal::OSRRelease(srs);
        Rf_error("cannot read the CRS %s", text(definition));
    }
    gdal::OSRSetAxisMappingStrategy(srs, OAMS_TRADITIONAL_GIS_ORDER);
    return srs;
}

extern "C" SEXP c_version() {
    return Rf_mkString(gdal::GDALVersionInfo("RELEASE_NAME"));
}

extern "C" SEXP c_has(SEXP name) {
    return Rf_ScalarLogical(gdal::has(text(name)));
}

extern "C" SEXP c_count(SEXP dsn) {
    GDALDatasetH ds = open_vector(dsn);
    double n = static_cast<double>(
        gdal::OGR_L_GetFeatureCount(gdal::GDALDatasetGetLayer(ds, 0), TRUE));
    gdal::GDALClose(ds);
    return Rf_ScalarReal(n);
}

extern "C" SEXP c_stream(SEXP dsn, SEXP stream) {
    GDALDatasetH ds = open_vector(dsn);
    char** options = gdal::CSLSetNameValue(nullptr, "GEOMETRY_ENCODING", "WKB");
    bool ok = gdal::OGR_L_GetArrowStream(
        gdal::GDALDatasetGetLayer(ds, 0),
        static_cast<ArrowArrayStream*>(R_ExternalPtrAddr(stream)), options);
    gdal::CSLDestroy(options);
    if (!ok) {
        gdal::GDALClose(ds);
        Rf_error("no Arrow stream");
    }
    return R_MakeExternalPtr(ds, R_NilValue, R_NilValue);
}

extern "C" SEXP c_close(SEXP dataset) {
    gdal::GDALClose(R_ExternalPtrAddr(dataset));
    R_ClearExternalPtr(dataset);
    return R_NilValue;
}

extern "C" SEXP c_transform(SEXP x, SEXP y, SEXP from, SEXP to) {
    SEXP out = PROTECT(Rf_allocVector(VECSXP, 2));
    SET_VECTOR_ELT(out, 0, Rf_duplicate(x));
    SET_VECTOR_ELT(out, 1, Rf_duplicate(y));
    OGRSpatialReferenceH source = make_crs(from);
    OGRSpatialReferenceH target = make_crs(to);
    OGRCoordinateTransformationH ct = gdal::OCTNewCoordinateTransformation(source, target);
    int ok = ct && gdal::OCTTransform(ct, Rf_length(x), REAL(VECTOR_ELT(out, 0)),
                                      REAL(VECTOR_ELT(out, 1)), nullptr);
    if (ct) gdal::OCTDestroyCoordinateTransformation(ct);
    gdal::OSRRelease(source);
    gdal::OSRRelease(target);
    if (!ok) Rf_error("the transformation failed");
    UNPROTECT(1);
    return out;
}
