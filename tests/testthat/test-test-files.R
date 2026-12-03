# test_dir() --------------------------------------------------------------

test_that("stops on failure", {
  withr::local_envvar(TESTTHAT_PARALLEL = "FALSE")
  expect_snapshot(error = TRUE, {
    test_dir(test_path("test_dir"), reporter = "silent")
  })
})

test_that("runs all tests and records output", {
  withr::local_envvar(TESTTHAT_PARALLEL = "FALSE")
  res <- test_dir(
    test_path("test_dir"),
    reporter = "silent",
    stop_on_failure = FALSE
  )
  df <- as.data.frame(res)
  df$user <- df$system <- df$real <- df$result <- NULL

  local_reproducible_output(width = 200)
  local_edition(3) # set to 2 in ./test_dir
  expect_snapshot_output(print(df))
})

test_that("complains if no files", {
  withr::local_envvar(TESTTHAT_PARALLEL = "FALSE")
  path <- withr::local_tempfile()
  dir.create(path)

  expect_snapshot(error = TRUE, test_dir(path))
})

test_that("can control if failures generate errors", {
  withr::local_envvar(TESTTHAT_PARALLEL = "FALSE")
  test_error <- function(...) {
    test_dir(test_path("test-error"), reporter = "silent", ...)
  }

  expect_snapshot(error = TRUE, test_error(stop_on_failure = TRUE))
  expect_no_error(test_error(stop_on_failure = FALSE))
})

test_that("can control if warnings errors", {
  withr::local_envvar(TESTTHAT_PARALLEL = "FALSE")
  test_warning <- function(...) {
    test_dir(test_path("test-warning"), reporter = "silent", ...)
  }

  expect_snapshot(error = TRUE, test_warning(stop_on_warning = TRUE))
  expect_no_error(test_warning(stop_on_warning = FALSE))
})

test_that("test_dir() can filter by desc and skips non-matching files", {
  withr::local_envvar(TESTTHAT_PARALLEL = "FALSE")

  # Matches two tests in test-basic.R and skips failing/erroring files
  res <- test_dir(
    test_path("test_dir"),
    desc = "logical tests",
    reporter = "silent"
  )
  df <- as.data.frame(res)
  expect_equal(
    df$test,
    c("logical tests act as expected", "logical tests ignore attributes")
  )
  expect_equal(df$file, c("test-basic.R", "test-basic.R"))

  # ProgressReporter does not emit lines for skipped files
  out <- capture.output(
    test_dir(
      test_path("test_dir"),
      desc = "logical tests",
      reporter = ProgressReporter$new(show_praise = FALSE)
    )
  )
  expect_true(any(grepl("basic", out, fixed = TRUE)))
  expect_false(any(grepl("failures", out, fixed = TRUE)))
  expect_false(any(grepl("errors", out, fixed = TRUE)))

  # Zero matches across all files returns empty results without error
  empty <- test_dir(
    test_path("test_dir"),
    desc = "does not match anything",
    reporter = "silent"
  )
  expect_length(empty, 0)

  expect_error(
    test_dir(test_path("test_dir"), desc = 1, reporter = "silent"),
    "character vector"
  )
  expect_error(
    test_dir(test_path("test_dir"), desc = NA_character_, reporter = "silent"),
    "missing values"
  )
})

test_that("test_dir() avoids starting parallel workers when desc matches <= 1 file", {
  withr::local_envvar(TESTTHAT_PARALLEL = "TRUE")

  # 1 matching file drops to serial (no "Starting ... test process" message)
  expect_no_message(
    capture.output(
      res <- test_dir(
        test_path("test_dir"),
        desc = "logical tests",
        reporter = "summary"
      )
    ),
    message = "Starting"
  )
  expect_equal(
    as.data.frame(res)$test,
    c("logical tests act as expected", "logical tests ignore attributes")
  )

  # 0 matching files drops to serial with default (NULL) reporter too
  expect_no_message(
    capture.output(
      empty <- test_dir(
        test_path("test_dir"),
        desc = "does not match anything"
      )
    ),
    message = "Starting"
  )
  expect_length(empty, 0)
})

test_that("test_local() can filter by desc", {
  withr::local_envvar(TESTTHAT_PARALLEL = "FALSE")
  res <- test_local(
    test_path("test-parallel", "ok"),
    desc = "good",
    reporter = "silent"
  )
  df <- as.data.frame(res)
  expect_equal(df$test, "this is good")
  expect_equal(df$failed, 0)
})

# test_file ---------------------------------------------------------------

test_that("can test single file", {
  out <- test_file(test_path("test_dir/test-basic.R"), reporter = "silent")
  expect_length(out, 5)
})

test_that("test_file() supports partial, multiple, and zero desc matches", {
  out <- test_file(
    test_path("test_dir/test-basic.R"),
    desc = "logical tests",
    reporter = "silent"
  )
  expect_equal(
    as.data.frame(out)$test,
    c("logical tests act as expected", "logical tests ignore attributes")
  )

  empty <- test_file(
    test_path("test_dir/test-basic.R"),
    desc = "does not match anything",
    reporter = "silent"
  )
  expect_length(empty, 0)
})

test_that("complains if file doesn't exist", {
  expect_snapshot(error = TRUE, test_file("DOESNTEXIST"))
})


# setup-teardown ----------------------------------------------------------

test_that("files created by setup still exist", {
  # These files should be created/delete by package-wide setup/teardown
  # We check that they exist here to make sure that they're not cleaned up
  # too early
  expect_true(file.exists("DELETE-ME"))
  expect_true(file.exists("DELETE-ME-2"))
})

# helpers -----------------------------------------------------------------

test_that("can filter test scripts", {
  x <- c("test-a.R", "test-b.R", "test-c.R")
  expect_equal(filter_test_scripts(x), x)
  expect_equal(filter_test_scripts(x, "a"), x[1])
  expect_equal(filter_test_scripts(x, "a", invert = TRUE), x[-1])

  # Strips prefix/suffix
  expect_equal(filter_test_scripts(x, "test"), character())
  expect_equal(filter_test_scripts(x, ".R"), character())
})

# ----------------------------------------------------------------------

test_that("can configure `load_all()` (#1636)", {
  path <- test_path("testConfigLoadAll")

  args <- find_load_all_args(path)
  expect_equal(args, list(export_all = FALSE, helpers = FALSE))

  results <- test_local(path, reporter = "silent")
  for (res in results) {
    expect_equal(sum(res[["failed"]]), 0)
  }
})

test_that("helpers are included in the testing environment", {
  expect_true("abcdefghi" %in% names(the$testing_env))
})
