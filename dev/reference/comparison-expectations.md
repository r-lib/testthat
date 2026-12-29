# Do you expect a value bigger or smaller than this?

These functions compare values of comparable data types, such as
numbers, dates, and times.

## Usage

``` r
expect_lt(object, expected, label = NULL, expected.label = NULL)

expect_lte(object, expected, label = NULL, expected.label = NULL)

expect_gt(object, expected, label = NULL, expected.label = NULL)

expect_gte(object, expected, label = NULL, expected.label = NULL)
```

## Arguments

- object, expected:

  A value to compare and its expected bound.

- label, expected.label:

  Used to customise failure messages. For expert use only.

## Details

- `expect_lt()` checks that `object` is less than `expected`.

- `expect_lte()` checks that `object` is less than or equal to
  `expected`.

- `expect_gt()` checks that `object` is greater than `expected`.

- `expect_gte()` checks that `object` is greater than or equal to
  `expected`.

## See also

Other expectations:
[`equality-expectations`](https://testthat.r-lib.org/dev/reference/equality-expectations.md),
[`expect_error()`](https://testthat.r-lib.org/dev/reference/expect_error.md),
[`expect_length()`](https://testthat.r-lib.org/dev/reference/expect_length.md),
[`expect_match()`](https://testthat.r-lib.org/dev/reference/expect_match.md),
[`expect_named()`](https://testthat.r-lib.org/dev/reference/expect_named.md),
[`expect_null()`](https://testthat.r-lib.org/dev/reference/expect_null.md),
[`expect_output()`](https://testthat.r-lib.org/dev/reference/expect_output.md),
[`expect_reference()`](https://testthat.r-lib.org/dev/reference/expect_reference.md),
[`expect_silent()`](https://testthat.r-lib.org/dev/reference/expect_silent.md),
[`inheritance-expectations`](https://testthat.r-lib.org/dev/reference/inheritance-expectations.md),
[`logical-expectations`](https://testthat.r-lib.org/dev/reference/logical-expectations.md)

## Examples

``` r
a <- 9
expect_lt(a, 10)
expect_lte(10, 10)

if (FALSE) { # \dontrun{
expect_lt(10, 10)
} # }

a <- 11
expect_gt(a, 10)
expect_gte(10, 10)
if (FALSE) { # \dontrun{
expect_gt(10, 10)
} # }
```
