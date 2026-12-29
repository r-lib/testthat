test_that("GitHub downloads suggest how to process copied snapshots", {
  skip_if_not_installed("gh")
  withr::local_dir(withr::local_tempdir())
  withr::local_options(list(cli.width = 200))
  local_mocked_bindings(
    gh_find_job = function(...) 1L,
    gh_find_artifact = function(...) 2L,
    gh_download_artifact = function(repository, artifact_id, path) {
      snaps <- file.path(path, "package", "tests", "testthat", "_snaps")
      dir.create(snaps, recursive = TRUE)
      writeLines("## Snapshot", file.path(snaps, "example.new.md"))
    }
  )

  download <- function(dest_dir) {
    messages <- character()
    withCallingHandlers(
      snapshot_download_gh("owner/package", "1", dest_dir),
      message = function(cnd) {
        messages <<- c(messages, conditionMessage(cnd))
        invokeRestart("muffleMessage")
      }
    )
    paste(messages, collapse = "\n")
  }

  for (dest_dir in c(".", "other package {example}")) {
    tests_dir <- file.path(dest_dir, "tests", "testthat")
    snaps <- file.path(tests_dir, "_snaps")
    dir.create(snaps, recursive = TRUE)

    messages <- download(dest_dir)
    expect_true(file.exists(file.path(snaps, "example.new.md")))
    args <- if (dest_dir == ".") {
      ""
    } else {
      'path = "other package {example}/tests/testthat"'
    }
    expect_match(
      messages,
      paste0("testthat::snapshot_accept(", args, ")"),
      fixed = TRUE
    )
    expect_match(
      messages,
      paste0("testthat::snapshot_review(", args, ")"),
      fixed = TRUE
    )

    messages <- download(dest_dir)
    expect_match(messages, "No new snapshots.", fixed = TRUE)
    expect_false(grepl("testthat::snapshot_accept", messages, fixed = TRUE))
    expect_false(grepl("testthat::snapshot_review", messages, fixed = TRUE))
  }
})
