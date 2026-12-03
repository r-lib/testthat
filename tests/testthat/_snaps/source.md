# source_file wraps error

    Code
      source_file(test_path("reporters/error-setup.R"), wrap = FALSE)
    Condition
      Error:
      ! Failed to evaluate 'reporters/error-setup.R'.
      Caused by error in `h()`:
      ! !

# checks its inputs

    Code
      source_file(1)
    Condition
      Error:
      ! `path` must be a single string, not the number 1.
    Code
      source_file("x")
    Condition
      Error:
      ! `path` does not exist.
    Code
      source_file(".", "x")
    Condition
      Error:
      ! `env` must be an environment, not the string "x".
    Code
      source_file(".", desc = 1)
    Condition
      Error:
      ! `desc` must be a character vector or `NULL`, not the number 1.
    Code
      source_file(".", desc = NA_character_)
    Condition
      Error:
      ! `desc` can't contain missing values.

# preserve srcrefs

    Code
      filter_desc(code, "foo")
    Output
      expression(test_that("foo", {
            # this is a comment
          }))

