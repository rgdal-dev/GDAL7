client_version <- function() .Call("c_version", PACKAGE = "gdal7client")

client_has <- function(name) .Call("c_has", name, PACKAGE = "gdal7client")

client_layer_count <- function(dsn) .Call("c_count", dsn, PACKAGE = "gdal7client")

client_read <- function(dsn) {
  stream <- nanoarrow::nanoarrow_allocate_array_stream()
  dataset <- .Call("c_stream", dsn, stream, PACKAGE = "gdal7client")
  on.exit(.Call("c_close", dataset, PACKAGE = "gdal7client"))
  out <- as.data.frame(stream)
  stream$release()
  out
}

client_transform <- function(x, y, from, to) {
  .Call("c_transform", as.double(x), as.double(y), from, to, PACKAGE = "gdal7client")
}
