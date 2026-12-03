test_that("detect number of cpus to use", {
  withr::local_options(Ncpus = 100L)
  withr::local_envvar(TESTTHAT_CPUS = NA)
  expect_equal(default_num_cpus(), 100L)

  withr::local_options(Ncpus = 100L)
  withr::local_envvar(TESTTHAT_CPUS = 10)
  expect_equal(default_num_cpus(), 100L)

  withr::local_options(list(Ncpus = NULL))
  withr::local_envvar(TESTTHAT_CPUS = NA)
  expect_equal(default_num_cpus(), 2L)

  withr::local_options(list(Ncpus = NULL))
  withr::local_envvar(TESTTHAT_CPUS = NA)
  expect_equal(default_num_cpus(), 2L)

  withr::local_options(list(Ncpus = NULL))
  withr::local_envvar(TESTTHAT_CPUS = 13)
  expect_equal(default_num_cpus(), 13L)
})

test_that("good error if bad option", {
  withr::local_options(Ncpus = "bad")
  expect_snapshot(default_num_cpus(), error = TRUE)
})

test_that("ok", {
  skip_on_covr()
  withr::local_envvar(c(TESTTHAT_PARALLEL = "TRUE"))
  # we cannot run these with the silent reporter, because it is not
  # parallel compatible, and they'll not run in parallel
  capture.output(suppressMessages(
    ret <- test_local(
      test_path("test-parallel", "ok"),
      reporter = "summary",
      stop_on_failure = FALSE
    )
  ))
  tdf <- as.data.frame(ret)
  tdf <- tdf[order(tdf$file), ]
  expect_equal(tdf$failed, c(0, 1, 0))
  expect_equal(tdf$skipped, c(FALSE, FALSE, TRUE))
})

test_that("fail", {
  skip_on_covr()
  withr::local_envvar(c(TESTTHAT_PARALLEL = "TRUE"))
  # we cannot run these with the silent reporter, because it is not
  # parallel compatible, and they'll not run in parallel
  capture.output(suppressMessages(
    ret <- test_local(
      test_path("test-parallel", "fail"),
      reporter = "summary",
      stop_on_failure = FALSE
    )
  ))
  tdf <- as.data.frame(ret)
  tdf <- tdf[order(tdf$file), ]
  expect_equal(tdf$failed, c(1))
})

test_that("snapshots", {
  skip_on_covr()
  skip_on_cran()
  withr::local_envvar(c(TESTTHAT_PARALLEL = "TRUE"))

  tmp <- withr::local_tempdir("testthat-snap-")
  file.copy(test_path("test-parallel", "snap"), tmp, recursive = TRUE)
  # we cannot run these with the silent reporter, because it is not
  # parallel compatible, and they'll not run in parallel
  capture.output(suppressMessages(
    ret <- test_local(
      file.path(tmp, "snap"),
      reporter = "summary",
      stop_on_failure = FALSE
    )
  ))
  tdf <- as.data.frame(ret)
  tdf <- tdf[order(tdf$file), ]
  expect_equal(tdf$failed, c(0, 0, 1))
  snaps <- file.path(tmp, "snap", "tests", "testthat", "_snaps")
  expect_true(file.exists(file.path(snaps, "snap-1.md")))
  expect_true(file.exists(file.path(snaps, "snap-2.md")))
  expect_true(file.exists(file.path(snaps, "snap-3.md")))
})

test_that("new snapshots are added", {
  skip_on_covr()
  skip_on_cran()
  withr::local_envvar(c(TESTTHAT_PARALLEL = "TRUE", CI = "false"))

  tmp <- withr::local_tempdir("testthat-snap-")
  file.copy(test_path("test-parallel", "snap"), tmp, recursive = TRUE)
  unlink(file.path(tmp, "snap", "tests", "testthat", "_snaps", "snap-2.md"))

  # we cannot run these with the silent reporter, because it is not
  # parallel compatible, and they'll not run in parallel
  capture.output(suppressMessages(
    ret <- test_local(
      file.path(tmp, "snap"),
      reporter = "summary",
      stop_on_failure = FALSE
    )
  ))
  tdf <- as.data.frame(ret)
  tdf <- tdf[order(tdf$file), ]
  expect_equal(tdf$failed, c(0, 0, 1))
  snaps <- file.path(tmp, "snap", "tests", "testthat", "_snaps")
  expect_true(file.exists(file.path(snaps, "snap-1.md")))
  expect_true(file.exists(file.path(snaps, "snap-2.md")))
  expect_true(file.exists(file.path(snaps, "snap-3.md")))
})

test_that("snapshots are removed if test file has no snapshots", {
  skip_on_covr()
  skip_on_cran()
  withr::local_envvar(c(TESTTHAT_PARALLEL = "TRUE"))

  tmp <- withr::local_tempdir("testthat-snap-")
  file.copy(test_path("test-parallel", "snap"), tmp, recursive = TRUE)
  writeLines(
    "test_that(\"2\", { expect_true(TRUE) })",
    file.path(tmp, "snap", "tests", "testthat", "test-snap-2.R")
  )

  # we cannot run these with the silent reporter, because it is not
  # parallel compatible, and they'll not run in parallel
  capture.output(suppressMessages(
    ret <- test_local(
      file.path(tmp, "snap"),
      reporter = "summary",
      stop_on_failure = FALSE
    )
  ))
  tdf <- as.data.frame(ret)
  tdf <- tdf[order(tdf$file), ]
  expect_equal(tdf$failed, c(0, 0, 1))
  snaps <- file.path(tmp, "snap", "tests", "testthat", "_snaps")
  expect_true(file.exists(file.path(snaps, "snap-1.md")))
  expect_false(file.exists(file.path(snaps, "snap-2.md")))
  expect_true(file.exists(file.path(snaps, "snap-3.md")))
})

test_that("snapshots are removed if test file is removed", {
  skip_on_covr()
  skip_on_cran()

  withr::local_envvar(c(TESTTHAT_PARALLEL = "TRUE"))
  withr::defer(unlink(tmp, recursive = TRUE))
  dir.create(tmp <- tempfile("testthat-snap-"))
  file.copy(test_path("test-parallel", "snap"), tmp, recursive = TRUE)
  unlink(file.path(tmp, "snap", "tests", "testthat", "test-snap-2.R"))
  withr::local_envvar(CI = NA_character_)
  # we cannot run these with the silent reporter, because it is not
  # parallel compatible, and they'll not run in parallel
  capture.output(suppressMessages(
    ret <- test_local(
      file.path(tmp, "snap"),
      reporter = "summary",
      stop_on_failure = FALSE
    )
  ))
  tdf <- as.data.frame(ret)
  tdf <- tdf[order(tdf$file), ]
  expect_equal(tdf$failed, c(0, 1))
  snaps <- file.path(tmp, "snap", "tests", "testthat", "_snaps")
  expect_true(file.exists(file.path(snaps, "snap-1.md")))
  expect_false(file.exists(file.path(snaps, "snap-2.md")))
  expect_true(file.exists(file.path(snaps, "snap-3.md")))
})

test_that("parallel respects desc across multiple files and skips non-matching files", {
  skip_on_covr()
  withr::local_envvar(c(TESTTHAT_PARALLEL = "TRUE"))

  tmp <- withr::local_tempdir("testthat-desc-")
  file.copy(test_path("test-parallel", "ok"), tmp, recursive = TRUE)
  writeLines(
    c(
      'test_that("this is good too", { expect_equal(1 + 1, 2) })',
      'test_that("this fails", { expect_equal(Sys.getpid(), 0L) })'
    ),
    file.path(tmp, "ok", "tests", "testthat", "test-ok-2.R")
  )

  # Chunky event loop (SummaryReporter) with 2 matching files runs in parallel
  expect_message(
    capture.output(
      ret <- test_local(
        file.path(tmp, "ok"),
        reporter = "summary",
        desc = "good"
      )
    ),
    "Starting 2 test processes"
  )
  tdf <- as.data.frame(ret)
  expect_setequal(tdf$test, c("this is good", "this is good too"))
  expect_equal(tdf$failed, c(0, 0))

  # Smooth event loop (ListReporter) with 2 matching files runs in parallel
  expect_message(
    capture.output(
      ret_smooth <- test_local(
        file.path(tmp, "ok"),
        reporter = "list",
        desc = "good"
      )
    ),
    "Starting 2 test processes"
  )
  expect_setequal(
    as.data.frame(ret_smooth)$test,
    c("this is good", "this is good too")
  )

  # Direct test_files_parallel() still tolerates 0-match files in chunky loop
  capture.output(suppressMessages(
    ret_direct <- test_files_parallel(
      test_dir = test_path("test-parallel", "ok", "tests", "testthat"),
      test_package = "ok",
      test_paths = c("test-ok-1.R", "test-ok-2.R"),
      reporter = find_reporter("summary"),
      desc = "does not match",
      load_package = "source"
    )
  ))
  expect_length(ret_direct, 0)
})

test_that("parallel snapshots preserve untouched tests on match and accept", {
  skip_on_covr()
  skip_on_cran()
  withr::local_envvar(c(TESTTHAT_PARALLEL = "TRUE", CI = "false"))

  tmp <- withr::local_tempdir("testthat-snap-")
  file.copy(test_path("test-parallel", "snap"), tmp, recursive = TRUE)
  writeLines(
    c(
      'test_that("snapshot", { expect_snapshot(1:10) })',
      'test_that("second test", { expect_snapshot(99) })'
    ),
    file.path(tmp, "snap", "tests", "testthat", "test-snap-1.R")
  )
  writeLines(
    c(
      'test_that("snapshot", { expect_snapshot(11:20) })',
      'test_that("second test two", { expect_snapshot(88) })'
    ),
    file.path(tmp, "snap", "tests", "testthat", "test-snap-2.R")
  )

  # Record all snapshots first
  capture.output(suppressMessages(
    test_local(
      file.path(tmp, "snap"),
      reporter = "summary",
      stop_on_failure = FALSE
    )
  ))
  snaps <- file.path(tmp, "snap", "tests", "testthat", "_snaps")
  snap1_before <- readLines(file.path(snaps, "snap-1.md"))
  snap2_before <- readLines(file.path(snaps, "snap-2.md"))

  # Run two matching files in parallel; untouched snapshots stay intact
  expect_message(
    capture.output(
      ret <- test_local(
        file.path(tmp, "snap"),
        reporter = "summary",
        desc = "second"
      )
    ),
    "Starting 2 test processes"
  )
  expect_setequal(as.data.frame(ret)$test, c("second test", "second test two"))
  expect_equal(readLines(file.path(snaps, "snap-1.md")), snap1_before)
  expect_equal(readLines(file.path(snaps, "snap-2.md")), snap2_before)
  expect_true(file.exists(file.path(snaps, "snap-3.md")))

  # Modifying one filtered test in parallel preserves untouched tests on accept
  writeLines(
    c(
      'test_that("snapshot", { expect_snapshot(1:10) })',
      'test_that("second test", { expect_snapshot(100) })'
    ),
    file.path(tmp, "snap", "tests", "testthat", "test-snap-1.R")
  )
  capture.output(suppressMessages(
    test_local(
      file.path(tmp, "snap"),
      reporter = "summary",
      desc = "second",
      stop_on_failure = FALSE
    )
  ))
  expect_true(file.exists(file.path(snaps, "snap-1.new.md")))
  suppressMessages(
    snapshot_accept(path = file.path(tmp, "snap", "tests", "testthat"))
  )
  accepted <- snap_from_md(readLines(file.path(snaps, "snap-1.md")))
  expect_equal(names(accepted), c("snapshot", "second test"))
  expect_true(any(grepl("100", accepted[["second test"]], fixed = TRUE)))
})
