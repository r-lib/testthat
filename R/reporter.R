#' Manage test reporting
#'
#' The job of a reporter is to aggregate the results from files, tests, and
#' expectations and display them in an informative way. Every testthat function
#' that runs multiple tests provides a `reporter` argument which you can
#' use to override the default (which is selected by [default_reporter()]).
#'
#' You only need to use this `Reporter` object directly if you are creating
#' a new reporter. Currently, creating new Reporters is undocumented,
#' so if you want to create your own, you'll need to make sure that you're
#' familiar with [R6](https://adv-r.hadley.nz/r6.html) and then need read the
#' source code for a few.
#'
#' @keywords internal
#' @export
#' @export Reporter
#' @aliases Reporter
#' @importFrom R6 R6Class
#' @family reporters
#' @examples
#' path <- testthat_example("success")
#'
#' test_file(path)
#' # Override the default by supplying the name of a reporter
#' test_file(path, reporter = "minimal")
Reporter <- R6::R6Class(
  "Reporter",
  public = list(
    capabilities = list(parallel_support = FALSE, parallel_updates = FALSE),
    start_reporter = function() {},
    start_context = function(context) {},
    start_test = function(context, test) {},
    start_file = function(filename) {},
    add_result = function(context, test, result) {},
    end_test = function(context, test) {},
    end_context = function(context) {},
    end_reporter = function() {},
    end_file = function() {},
    is_full = function() FALSE,
    update = function() {},

    width = 80,
    unicode = TRUE,
    crayon = TRUE,
    rstudio = TRUE,
    hyperlinks = TRUE,

    out = NULL,

    initialize = function(file = getOption("testthat.output_file", stdout())) {
      if (is.character(file)) {
        file <- normalizePath(file, mustWork = FALSE)
      }
      self$out <- file
      if (is.character(self$out) && file.exists(self$out)) {
        # If writing to a file, overwrite it if it exists
        file.remove(self$out)
      }

      # Capture at init so not affected by test settings
      self$width <- cli::console_width()
      self$unicode <- cli::is_utf8_output()
      self$crayon <- cli::num_ansi_colors() > 1
      self$rstudio <- Sys.getenv("RSTUDIO") == "1"
      self$hyperlinks <- cli::ansi_hyperlink_types()[["run"]]
    },

    # To be used when the reporter needs to produce output inside of an active
    # test, which is almost always from $add_result()
    local_user_output = function(.env = parent.frame()) {
      local_reproducible_output(
        width = self$width,
        crayon = self$crayon,
        rstudio = self$rstudio,
        hyperlinks = self$hyperlinks,
        .env = .env
      )
      # Can't set unicode with local_reproducible_output() because it can
      # generate a skip if you're temporarily using a non-UTF-8 locale
      withr::local_options(cli.unicode = self$unicode, .local_envir = .env)
    },

    cat_tight = function(...) {
      cat(..., sep = "", file = self$out, append = TRUE)
    },

    cat_line = function(...) {
      cli::cat_line(..., file = self$out)
    },

    rule = function(...) {
      cli::cat_rule(..., file = self$out)
    },

    # The live parallel loop selects the current test before replaying events.
    .resume_test = function(context, test) {
      local_resuming_test(private)
      self$start_test(context, test)
    },

    # The hierarchy of contexts are implied - a context starts with a
    # call to context(), and ends either with the end of the file, or
    # with the next call to context() in the same file. These private
    # methods paper over the details so that context appear to work
    # in the same way as tests and expectations.
    .context = NULL,
    .start_context = function(context) {
      if (!is.null(self$.context)) {
        self$end_context(self$.context)
      }
      self$.context <- context
      self$start_context(context)

      invisible()
    },
    end_context_if_started = function(context) {
      if (!is.null(self$.context)) {
        self$end_context(self$.context)
        self$.context <- NULL
      }
      invisible()
    }
  ),
  private = list(resuming_test = FALSE)
)

local_resuming_test <- function(private, frame = caller_env()) {
  old <- private$resuming_test
  private$resuming_test <- TRUE
  withr::defer(private$resuming_test <- old, frame)
}

#' Determine default reporters
#'
#' @description
#' These three functions are used to determine the default reporters used
#' for `test_dir()`, `test_file()`, and `test_package()`:
#'
#' * `default_reporter()` returns the default reporter for [test_dir()].
#'   If `parallel` is `TRUE`, it uses [ParallelProgressReporter], which you
#'   can override with option `testthat.default_parallel_reporter`.
#'   If `parallel` is `FALSE`, it uses [ProgressReporter], which you
#'   can override with option `testthat.default_reporter`.
#'
#' * `default_compact_reporter()` returns the default reporter for
#'   [test_file()]. It defaults to [CompactProgressReporter], which you can
#'   override with the `testthat.default_compact_reporter` option.
#'
#' * `check_reporter()` returns the default reporter for [test_package()].
#'   It defaults to [CheckReporter], which you can override with the
#'   `testthat.default_check_reporter` option.
#'
#' Both `default_reporter()` and `default_compact_reporter()` will use
#' [LlmReporter] if it appears that the tests are being run by a coding agent.
#'
#' @param parallel If `TRUE`, return a reporter suitable for parallel testing.
#' @export
#' @keywords internal
default_reporter <- function(parallel = FALSE) {
  if (is_llm()) {
    "Llm"
  } else if (parallel) {
    getOption("testthat.default_parallel_reporter", "ParallelProgress")
  } else {
    getOption("testthat.default_reporter", "Progress")
  }
}

#' @export
#' @rdname default_reporter
default_compact_reporter <- function() {
  if (is_llm()) {
    "Llm"
  } else {
    getOption("testthat.default_compact_reporter", "CompactProgress")
  }
}

#' @export
#' @rdname default_reporter
check_reporter <- function() {
  getOption("testthat.default_check_reporter", "Check")
}
