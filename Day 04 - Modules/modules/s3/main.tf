resource "aws_s3_bucket" "shubham_s3" {
  bucket = var.s3_bucket_name
}

# The inline `versioning { }` block inside aws_s3_bucket is deprecated
# (AWS provider v4+). Versioning is now a separate resource.
resource "aws_s3_bucket_versioning" "shubham_s3_versioning" {
  bucket = aws_s3_bucket.shubham_s3.id

  versioning_configuration {
    status = "Enabled"
  }
}
