test_that("can establish local snapshotter for testing", {
  snapper <- local_test_snapshotter()

  snapper$start_file("snapshot-1", "test")
  expect_true(snapper$is_active())
  expect_equal(snapper$file, "snapshot-1")
  expect_equal(snapper$test, "test")
})

test_that("basic workflow", {
  local_on_cran(FALSE)

  path <- withr::local_tempdir()
  snapper <- local_test_snapshotter(snap_dir = path)
  snapper$start_file("snapshot-2")
  # output if not active (because test not set here)
  expect_snapshot_output("x") |>
    expect_message("Can't save") |>
    expect_output("[1] \"x\"", fixed = TRUE)

  # warns on first creation
  snapper$start_file("snapshot-2", "test")
  expect_warning(expect_snapshot_output("x"), "Adding new")
  snapper$end_file()
  expect_true(file.exists(file.path(path, "snapshot-2.md")))
  expect_false(file.exists(file.path(path, "snapshot-2.new.md")))

  # succeeds if unchanged
  snapper$start_file("snapshot-2", "test")
  expect_success(expect_snapshot_output("x"))
  snapper$end_file()
  expect_true(file.exists(file.path(path, "snapshot-2.md")))
  expect_false(file.exists(file.path(path, "snapshot-2.new.md")))

  # fails if changed
  snapper$start_file("snapshot-2", "test")
  expect_failure(expect_snapshot_output("y"))
  snapper$end_file()
  expect_true(file.exists(file.path(path, "snapshot-2.md")))
  expect_true(file.exists(file.path(path, "snapshot-2.new.md")))
})

test_that("defaults to failing on CI", {
  local_on_cran(FALSE)
  withr::local_envvar(CI = "true")

  path <- withr::local_tempdir()
  snapper <- local_snapshotter(snap_dir = path)
  snapper$start_file("snapshot-2")
  # warns on first creation
  snapper$start_file("snapshot-2", "test")
  expect_error(expect_snapshot_output("x"), "Adding new")
})

test_that("only create new files for changed variants", {
  local_on_cran(FALSE)

  snapper <- local_test_snapshotter()
  snapper$start_file("variants", "test")
  expect_warning(expect_snapshot_output("x"), "Adding new")
  expect_warning(expect_snapshot_output("x", variant = "a"), "Adding new")
  expect_warning(expect_snapshot_output("x", variant = "b"), "Adding new")
  snapper$end_file()
  expect_setequal(
    snapper$snap_files(),
    c("variants.md", "a/variants.md", "b/variants.md")
  )

  # failure in default
  snapper$start_file("variants", "test")
  expect_failure(expect_snapshot_output("y"))
  expect_success(expect_snapshot_output("x", variant = "a"))
  expect_success(expect_snapshot_output("x", variant = "b"))
  snapper$end_file()
  expect_setequal(
    snapper$snap_files(),
    c("variants.md", "variants.new.md", "a/variants.md", "b/variants.md")
  )
  unlink(file.path(snapper$snap_dir, "variants.new.md"))

  # failure in variant
  snapper$start_file("variants", "test")
  expect_success(expect_snapshot_output("x"))
  expect_success(expect_snapshot_output("x", variant = "a"))
  expect_failure(expect_snapshot_output("y", variant = "b"))
  snapper$end_file()
  expect_setequal(
    snapper$snap_files(),
    c("variants.md", "a/variants.md", "b/variants.md", "b/variants.new.md")
  )
})

test_that("only reverting change in variant deletes .new", {
  local_on_cran(FALSE)

  snapper <- local_test_snapshotter()
  snapper$start_file("v", "test")
  expect_warning(expect_snapshot_output("x", variant = "a"), "Adding new")
  expect_warning(expect_snapshot_output("x", variant = "b"), "Adding new")
  snapper$end_file()
  expect_setequal(snapper$snap_files(), c("a/v.md", "b/v.md"))

  # failure
  snapper$start_file("v", "test")
  expect_failure(expect_snapshot_output("y", variant = "a"))
  snapper$end_file()
  expect_setequal(snapper$snap_files(), c("a/v.md", "b/v.md", "a/v.new.md"))

  # success
  snapper$start_file("v", "test")
  expect_success(expect_snapshot_output("x", variant = "a"))
  snapper$end_file()
  expect_setequal(snapper$snap_files(), c("a/v.md", "b/v.md"))
})


test_that("removing tests removes snap file", {
  local_on_cran(FALSE)

  path <- withr::local_tempdir()
  snapper <- local_test_snapshotter(snap_dir = path)
  snapper$start_file("snapshot-3", "test")
  expect_warning(expect_snapshot_output("x"), "Adding new")
  snapper$end_file()
  expect_true(file.exists(file.path(path, "snapshot-3.md")))

  snapper$start_file("snapshot-3", "test")
  snapper$end_file()
  expect_false(file.exists(file.path(path, "snapshot-3.md")))
})

test_that("errors in test doesn't change snapshot", {
  local_on_cran(FALSE)
  snapper <- local_test_snapshotter()

  # First run
  snapper$start_file("snapshot-5", "test")
  expect_warning(expect_snapshot_output("x"), "Adding new")
  snapper$end_file()

  # Second run has error
  snapper$start_file("snapshot-5", "test")
  snapper$add_result(NULL, NULL, as.expectation(simpleError("error")))
  snapper$end_file()

  # Third run
  snapper$start_file("snapshot-5", "test")
  expect_warning(expect_snapshot_output("x"), NA)
  snapper$end_file()

  # No warning if snapshot already happened
  snapper$start_file("snapshot-5", "test")
  expect_snapshot_output("x")
  expect_warning(
    snapper$add_result(NULL, NULL, as.expectation(simpleError("error"))),
    NA
  )
  snapper$end_file()
})

test_that("skips and unexpected errors reset snapshots", {
  regenerate <- FALSE

  if (regenerate) {
    withr::local_envvar(c(TESTTHAT_REGENERATE_SNAPS = "true"))
  }

  catch_cnd(
    test_file(
      test_path("test-snapshot", "test-snapshot.R"),
      reporter = NULL
    )
  )

  path <- "test-snapshot/_snaps/snapshot.md"
  snaps <- snap_from_md(brio::read_lines(path))
  titles <- c("errors reset snapshots", "skips reset snapshots")
  expect_true(all(titles %in% names(snaps)))
})

test_that("`expect_error()` can fail inside `expect_snapshot()`", {
  out <- test_file(
    test_path("test-snapshot", "test-expect-condition.R"),
    reporter = NULL
  )
  err <- out[[1]]$results[[1]]
  expect_snapshot(err$message)
})


test_that("can filter with desc", {
  path <- withr::local_tempdir()

  # First record some results
  suppressWarnings({
    snapper <- local_test_snapshotter(snap_dir = path)
    snapper$start_file("snapshot")
    snapper$start_test(test = "x")
    expect_snapshot_output(cat("x"), cran = TRUE)
    snapper$end_test()
    snapper$start_test(test = "y")
    expect_snapshot_output(cat("y"), cran = TRUE)
    snapper$end_test()
    snapper$end_file()
  })
  snaps_all <- readLines(file.path(path, "snapshot.md"))

  # Now pretend we just ran one
  snapper <- local_test_snapshotter(snap_dir = path, desc = "x")
  snapper$start_file("snapshot")
  snapper$start_test(test = "x")
  expect_snapshot_output(cat("x"), cran = TRUE)
  snapper$end_test()
  snapper$end_file()
  snaps_filtered <- readLines(file.path(path, "snapshot.md"))

  expect_equal(snaps_all, snaps_filtered)
})

test_that("partial and multiple desc matches preserve untouched snapshots", {
  path <- withr::local_tempdir()

  suppressWarnings({
    snapper <- local_test_snapshotter(snap_dir = path)
    snapper$start_file("snapshot")
    snapper$start_test(test = "first part")
    expect_snapshot_output(cat("1"), cran = TRUE)
    snapper$end_test()
    snapper$start_test(test = "untouched")
    expect_snapshot_output(cat("keep"), cran = TRUE)
    snapper$end_test()
    snapper$start_test(test = "second part")
    expect_snapshot_output(cat("2"), cran = TRUE)
    snapper$end_test()
    snapper$end_file()
  })
  snaps_all <- readLines(file.path(path, "snapshot.md"))

  # Partial desc matches two tests (neither starting with "part") without
  # duplicating snapshots or dropping "untouched"
  snapper <- local_test_snapshotter(snap_dir = path, desc = "part")
  snapper$start_file("snapshot")
  snapper$start_test(test = "first part")
  expect_snapshot_output(cat("1"), cran = TRUE)
  snapper$end_test()
  snapper$start_test(test = "second part")
  expect_snapshot_output(cat("2"), cran = TRUE)
  snapper$end_test()
  snapper$end_file()

  expect_equal(readLines(file.path(path, "snapshot.md")), snaps_all)
})

test_that("changed snapshot under desc preserves untouched tests in .new.md", {
  local_on_cran(FALSE)
  dir <- withr::local_tempdir()
  path <- file.path(dir, "_snaps")

  suppressWarnings({
    snapper <- local_test_snapshotter(snap_dir = path)
    snapper$start_file("snapshot")
    snapper$start_test(test = "alpha")
    expect_snapshot_output(cat("a1"), cran = TRUE)
    snapper$end_test()
    snapper$start_test(test = "beta")
    expect_snapshot_output(cat("b1"), cran = TRUE)
    snapper$end_test()
    snapper$end_file()
  })

  snapper <- local_test_snapshotter(snap_dir = path, desc = "alpha")
  snapper$start_file("snapshot")
  snapper$start_test(test = "alpha")
  expect_failure(expect_snapshot_output(cat("a2"), cran = TRUE))
  snapper$end_test()
  snapper$end_file()

  expect_true(file.exists(file.path(path, "snapshot.new.md")))
  new_snaps <- snap_from_md(readLines(file.path(path, "snapshot.new.md")))
  expect_equal(names(new_snaps), c("alpha", "beta"))
  expect_equal(new_snaps$alpha, "a2")
  expect_equal(new_snaps$beta, "b1")

  suppressMessages(snapshot_accept(path = dir))
  accepted <- snap_from_md(readLines(file.path(path, "snapshot.md")))
  expect_equal(names(accepted), c("alpha", "beta"))
  expect_equal(accepted$alpha, "a2")
  expect_equal(accepted$beta, "b1")
})

test_that("desc filtering preserves untouched variants and updates touched variants", {
  local_on_cran(FALSE)
  dir <- withr::local_tempdir()
  path <- file.path(dir, "_snaps")

  suppressWarnings({
    snapper <- local_test_snapshotter(snap_dir = path)
    snapper$start_file("var")
    snapper$start_test(test = "alpha")
    expect_snapshot_output(cat("a1-v1"), cran = TRUE, variant = "v1")
    expect_snapshot_output(cat("a1-v2"), cran = TRUE, variant = "v2")
    snapper$end_test()
    snapper$start_test(test = "beta")
    expect_snapshot_output(cat("b1-v1"), cran = TRUE, variant = "v1")
    expect_snapshot_output(cat("b1-v2"), cran = TRUE, variant = "v2")
    snapper$end_test()
    snapper$end_file()
  })
  v2_before <- readLines(file.path(path, "v2", "var.md"))

  # Run alpha on v1 only with a changed snapshot: v2 must stay untouched and
  # v1/var.new.md must retain beta
  snapper <- local_test_snapshotter(snap_dir = path, desc = "alpha")
  snapper$start_file("var")
  snapper$start_test(test = "alpha")
  expect_failure(
    expect_snapshot_output(cat("a2-v1"), cran = TRUE, variant = "v1")
  )
  snapper$end_test()
  snapper$end_file()

  expect_equal(readLines(file.path(path, "v2", "var.md")), v2_before)
  expect_false(file.exists(file.path(path, "v2", "var.new.md")))

  v1_new <- snap_from_md(readLines(file.path(path, "v1", "var.new.md")))
  expect_equal(names(v1_new), c("alpha", "beta"))
  expect_equal(v1_new$alpha, "a2-v1")
  expect_equal(v1_new$beta, "b1-v1")

  suppressMessages(snapshot_accept(path = dir))
  v1_accepted <- snap_from_md(readLines(file.path(path, "v1", "var.md")))
  expect_equal(v1_accepted$alpha, "a2-v1")
  expect_equal(v1_accepted$beta, "b1-v1")
  expect_equal(readLines(file.path(path, "v2", "var.md")), v2_before)
})

test_that("skip or error under desc preserves snapshots in .new.md and lazy variants", {
  local_on_cran(FALSE)
  path <- withr::local_tempdir()

  suppressWarnings({
    snapper <- local_test_snapshotter(snap_dir = path)
    snapper$start_file("skipvar")
    snapper$start_test(test = "part 1")
    expect_snapshot_output(cat("d1"), cran = TRUE)
    expect_snapshot_output(cat("v1-a"), cran = TRUE, variant = "v1")
    snapper$end_test()
    snapper$start_test(test = "part 2")
    expect_snapshot_output(cat("d2"), cran = TRUE)
    expect_snapshot_output(cat("v1-b"), cran = TRUE, variant = "v1")
    snapper$end_test()
    snapper$end_file()
  })

  # part 1 skips before taking any snapshots; part 2 changes both _default and v1
  snapper <- local_test_snapshotter(snap_dir = path, desc = "part")
  snapper$start_file("skipvar")
  snapper$start_test(test = "part 1")
  snapper$add_result(NULL, NULL, as.expectation(simpleError("boom")))
  snapper$end_test()
  snapper$start_test(test = "part 2")
  expect_failure(expect_snapshot_output(cat("d2-new"), cran = TRUE))
  expect_failure(
    expect_snapshot_output(cat("v1-b-new"), cran = TRUE, variant = "v1")
  )
  snapper$end_test()
  snapper$end_file()

  default_new <- snap_from_md(readLines(file.path(path, "skipvar.new.md")))
  expect_equal(names(default_new), c("part 1", "part 2"))
  expect_equal(default_new[["part 1"]], "d1")
  expect_equal(default_new[["part 2"]], "d2-new")

  v1_cur <- snap_from_md(readLines(file.path(path, "v1", "skipvar.md")))
  expect_equal(names(v1_cur), c("part 1", "part 2"))
  expect_equal(v1_cur[["part 1"]], "v1-a")
  expect_equal(v1_cur[["part 2"]], "v1-b")

  v1_new <- snap_from_md(readLines(file.path(path, "v1", "skipvar.new.md")))
  expect_equal(names(v1_new), c("part 1", "part 2"))
  expect_equal(v1_new[["part 1"]], "v1-a")
  expect_equal(v1_new[["part 2"]], "v1-b-new")
})

test_that("desc filtering does not delete file snapshots from unrun tests", {
  local_on_cran(FALSE)
  withr::local_envvar(CI = "false")

  dir <- withr::local_tempdir()
  writeLines(
    c(
      'local_edition(3)',
      'test_that("alpha", {',
      '  p <- withr::local_tempfile()',
      '  writeLines("a", p)',
      '  expect_snapshot_file(p, "a.txt")',
      '})',
      'test_that("beta", {',
      '  expect_true(TRUE)',
      '})'
    ),
    file.path(dir, "test-filesnap.R")
  )

  suppressWarnings(test_dir(dir, reporter = "silent"))
  expect_true(file.exists(file.path(dir, "_snaps", "filesnap", "a.txt")))

  test_dir(dir, desc = "beta", reporter = "silent")
  expect_true(file.exists(file.path(dir, "_snaps", "filesnap", "a.txt")))
})
