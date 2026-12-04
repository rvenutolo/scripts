# Backticks in these fixtures are Markdown code delimiters, not shell expansion.
# shellcheck disable=SC2016

bats_require_minimum_version 1.5.0

setup() {
  load '../test_helper/common'
  CHECK="${REPO_DIR}/.ci/rewrite-readme-links"
  BASE='https://example.test/r/blob/main/'
}

@test "dies when given no arguments" {
  run "${CHECK}" <<< '[a](x)'
  assert_failure 1
  assert_output --partial 'usage'
}

@test "dies when given two arguments" {
  run "${CHECK}" "${BASE}" extra <<< '[a](x)'
  assert_failure 1
  assert_output --partial 'usage'
}

@test "dies on an empty base" {
  run "${CHECK}" '' <<< '[a](x)'
  assert_failure 1
  assert_output --partial 'usage'
}

@test "fails on empty input" {
  run --separate-stderr "${CHECK}" "${BASE}" < '/dev/null'
  assert_failure 1
  assert_stderr --partial 'input is empty'
}

@test "rewrites a relative link and keeps its fragment" {
  run "${CHECK}" "${BASE}" <<< '[a](docs/x.md#y)'
  assert_success
  assert_output '[a](https://example.test/r/blob/main/docs/x.md#y)'
}

@test "leaves scheme, anchor, and absolute targets" {
  local -r line='[a](https://x.test) [b](#h) [c](/p) [d](mailto:a@b.test)'
  run "${CHECK}" "${BASE}" <<< "${line}"
  assert_success
  assert_output "${line}"
}

@test "rewrites the outer link around an absolute image" {
  run "${CHECK}" "${BASE}" <<< '[![b](https://i.test/b.svg)](LICENSE)'
  assert_success
  assert_output '[![b](https://i.test/b.svg)](https://example.test/r/blob/main/LICENSE)'
}

@test "rewrites two links on one line independently" {
  run "${CHECK}" "${BASE}" <<< 'see [a](x.md) and [b](y/z)'
  assert_success
  assert_output 'see [a](https://example.test/r/blob/main/x.md) and [b](https://example.test/r/blob/main/y/z)'
}

@test "rewrites a target with a title" {
  run "${CHECK}" "${BASE}" <<< '[t](x.md "T")'
  assert_success
  assert_output '[t](https://example.test/r/blob/main/x.md "T")'
}

@test "rewrites a target containing parens" {
  run "${CHECK}" "${BASE}" <<< '[p](foo_(bar).md)'
  assert_success
  assert_output '[p](<https://example.test/r/blob/main/foo_(bar).md>)'
}

@test "rewrites an angle-bracket target with a space" {
  run "${CHECK}" "${BASE}" <<< '[q](<my file.md>)'
  assert_success
  assert_output '[q](https://example.test/r/blob/main/my%20file.md)'
}

@test "rewrites a reference definition" {
  local -r input=$'[r][ref]\n\n[ref]: docs/r.md'
  run "${CHECK}" "${BASE}" <<< "${input}"
  assert_success
  assert_output $'[r][ref]\n\n[ref]: https://example.test/r/blob/main/docs/r.md'
}

@test "leaves an absolute reference definition" {
  local -r input=$'[r][ref]\n\n[ref]: https://x.test/r'
  run "${CHECK}" "${BASE}" <<< "${input}"
  assert_success
  assert_output "${input}"
}

@test "rewrites a link in a table cell" {
  local -r input=$'| a |\n| - |\n| [x](y) |'
  run "${CHECK}" "${BASE}" <<< "${input}"
  assert_success
  assert_output --partial '[x](https://example.test/r/blob/main/y)'
}

@test "leaves front matter unchanged" {
  local -r input=$'---\nlink: x.md\n---\n\n[a](x)'
  run "${CHECK}" "${BASE}" <<< "${input}"
  assert_success
  assert_output $'---\nlink: x.md\n---\n\n[a](https://example.test/r/blob/main/x)'
}

@test "leaves links inside a backtick fence" {
  local -r input=$'```md\n[a](x)\n```\n\n[b](y)'
  run "${CHECK}" "${BASE}" <<< "${input}"
  assert_success
  assert_output $'```md\n[a](x)\n```\n\n[b](https://example.test/r/blob/main/y)'
}

@test "leaves links inside a tilde fence holding a backtick line" {
  local -r input=$'~~~\n```\n[a](x)\n~~~\n\n[b](y)'
  run "${CHECK}" "${BASE}" <<< "${input}"
  assert_success
  assert_output --partial $'```\n[a](x)\n'
  assert_output --partial '[b](https://example.test/r/blob/main/y)'
}

@test "leaves links inside a fence nested in a list" {
  local -r input=$'- a\n  - b\n\n    ```sh\n    see [x](y)\n    ```'
  run "${CHECK}" "${BASE}" <<< "${input}"
  assert_success
  assert_output --partial 'see [x](y)'
}

@test "leaves links inside a fence in a blockquote" {
  local -r input=$'> ```\n> [a](x)\n> ```'
  run "${CHECK}" "${BASE}" <<< "${input}"
  assert_success
  assert_output --partial '> [a](x)'
}

@test "leaves links inside an indented code block" {
  local -r input=$'para\n\n    [a](x)'
  run "${CHECK}" "${BASE}" <<< "${input}"
  assert_success
  assert_output --partial '[a](x)'
  refute_output --partial 'example.test'
}

@test "leaves links inside a code span and rewrites one after it" {
  run "${CHECK}" "${BASE}" <<< 'use `[a](x)` then [b](y)'
  assert_success
  assert_output 'use `[a](x)` then [b](https://example.test/r/blob/main/y)'
}

@test "leaves links inside a double-backtick span holding a backtick" {
  run "${CHECK}" "${BASE}" <<< 'use `` a ` [a](x) `` then [b](y)'
  assert_success
  assert_output 'use `` a ` [a](x) `` then [b](https://example.test/r/blob/main/y)'
}

@test "leaves links inside a code span that spans lines" {
  local -r input=$'a `[b](y)\ncont` [c](z)'
  run "${CHECK}" "${BASE}" <<< "${input}"
  assert_success
  assert_output --partial '[b](y)'
  assert_output --partial '[c](https://example.test/r/blob/main/z)'
}

@test "does not check an image or raw HTML inside code" {
  local -r input=$'use `![i](img.png)` here\n\n```html\n<img src="x.png">\n```'
  run "${CHECK}" "${BASE}" <<< "${input}"
  assert_success
}

@test "fails on a relative image" {
  run --separate-stderr "${CHECK}" "${BASE}" <<< '![i](img.png)'
  assert_failure 1
  assert_stderr --partial 'line 1: relative image link: img.png'
}

@test "fails on a relative image whose alt text wraps" {
  run --separate-stderr "${CHECK}" "${BASE}" <<< $'![long\nalt](p.png)'
  assert_failure 1
  assert_stderr --partial 'line 1: relative image link: p.png'
}

@test "fails on a relative image through a reference" {
  run --separate-stderr "${CHECK}" "${BASE}" <<< $'![i][r]\n\n[r]: pic.png'
  assert_failure 1
  assert_stderr --partial 'relative image link: pic.png'
}

@test "accepts an absolute image" {
  run "${CHECK}" "${BASE}" <<< '![i](https://i.test/p.png)'
  assert_success
  assert_output '![i](https://i.test/p.png)'
}

@test "fails on a relative src in a raw HTML block" {
  run --separate-stderr "${CHECK}" "${BASE}" <<< $'text\n\n<img src="x.png">'
  assert_failure 1
  assert_stderr --partial 'line 3: relative link in raw HTML: x.png'
}

@test "fails on a relative href in inline raw HTML" {
  run --separate-stderr "${CHECK}" "${BASE}" <<< 'see <a href="docs/">docs</a>'
  assert_failure 1
  assert_stderr --partial 'line 1: relative link in raw HTML: docs/'
}

@test "accepts absolute, anchor, and rooted raw HTML values" {
  local -r line='<a href="#h">h</a> <a href="https://x.test">x</a> <img src="/abs.png">'
  run "${CHECK}" "${BASE}" <<< "${line}"
  assert_success
}

@test "fails on a relative srcset candidate in raw HTML" {
  local -r line='<picture><source srcset="https://e.test/l.png 1x, dark.png 2x"><img src="https://e.test/x.png"></picture>'
  run --separate-stderr "${CHECK}" "${BASE}" <<< "${line}"
  assert_failure 1
  assert_stderr --partial 'line 1: relative link in raw HTML: dark.png'
}

@test "accepts a srcset of absolute candidates" {
  run "${CHECK}" "${BASE}" <<< '<img srcset="https://e.test/a.png 1x, /b.png 2x" src="/c.png">'
  assert_success
}

@test "does not check a tag inside an HTML comment" {
  run "${CHECK}" "${BASE}" <<< $'text\n\n<!-- <img src="x.png"> -->'
  assert_success
}

@test "does not read a data-src attribute as a link" {
  run "${CHECK}" "${BASE}" <<< '<div data-src="x.png">a</div>'
  assert_success
}

@test "fails on input of only blank lines" {
  run --separate-stderr "${CHECK}" "${BASE}" <<< $'\n\n'
  assert_failure 1
  assert_stderr --partial 'input is empty'
}

@test "reports every error" {
  local -r input=$'ok\n\n![i](a.png)\n\nok\n\n<img src="b.png">'
  run --separate-stderr "${CHECK}" "${BASE}" <<< "${input}"
  assert_failure 1
  assert_stderr --partial 'line 3: relative image link: a.png'
  assert_stderr --partial 'line 7: relative link in raw HTML: b.png'
}

@test "the README differs only in its rewritten targets" {
  local -r base='https://github.com/rvenutolo/scripts/blob/main/'
  run --separate-stderr "${CHECK}" "${base}" < "${REPO_DIR}/README.md"
  assert_success
  local -r stripped="${BATS_TEST_TMPDIR}/stripped.md"
  printf '%s\n' "${output}" | sed "s#](${base}#](#g" > "${stripped}"
  run cmp "${stripped}" "${REPO_DIR}/README.md"
  assert_success
}
