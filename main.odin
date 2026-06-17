package main

import "core:bufio"
import "core:fmt"
import "core:os"
import "core:strings"
import "core:text/regex"

usage_description :: `Usage: align [separator]

Reads lines from stdin and aligns them by a common column.

Without a separator, aligns at the first word boundary on each line.
With a separator, aligns all lines at the first occurrence of that string.

The provided separator can be literal value or a regular expression, which
should be quoted. For example, the expression "[A-Z][a-z]+" will match a
word that starts with an uppercase letter.

The align utility is meant to be used in combination with other tools that
pipe content into stdin for manipulation, such as a text editor.

Given, for example, a selection from a config file:

    name = "AmazingApp"
    version = "0.1.0"
    description = "Amazing App does amazing things"

The following command will align the content to the '=' character:

    align =

The selection becomes:

    name        = "AmazingApp"
    version     = "0.1.0"
    description = "Amazing App does amazing things"`

main :: proc() {
	if len(os.args) > 1 {
		if (os.args[1] == "--help" || os.args[1] == "-h") {
			fmt.println(usage_description)
			os.exit(1)
		}
	}

	pattern_string: string
	pattern: regex.Regular_Expression
	err: regex.Error

	if len(os.args) > 1 {
		pattern_string = os.args[1]
	} else {
		pattern_string = `\s\S`
	}

	pattern, err = regex.create(pattern_string)
	if err != nil {
		fmt.fprintln(os.stderr, err)
		os.exit(1)
	}
	defer regex.destroy(pattern)

	scanner: bufio.Scanner
	bufio.scanner_init(&scanner, os.to_reader(os.stdin))
	defer bufio.scanner_destroy(&scanner)

	space: string
	max_offset := 0
	spaces: [dynamic]string
	lines: [dynamic]string
	offsets: [dynamic]int
	defer delete(spaces)
	defer delete(lines)
	defer delete(offsets)

	leading_space_pattern: regex.Regular_Expression
	leading_space_pattern, err = regex.create(`^\s*\S`)
	if err != nil {
		fmt.printf("Error creating regular expression: %v", err)
		os.exit(1)
	}
	defer regex.destroy(leading_space_pattern)


	for bufio.scan(&scanner) {
		line := bufio.scanner_text(&scanner)
		space, line = split_leading_space(line, leading_space_pattern)
		matches, ok := regex.match(pattern, line)
		defer regex.destroy_capture(matches)

		if ok {
			offset := matches.pos[0][0]
			append(&offsets, offset)

			if offset > max_offset {
				max_offset = offset
			}
		} else {
			append(&offsets, 0)
		}

		append(&spaces, space)
		append(&lines, line)
	}

	for line, i in lines {
		space := spaces[i]
		offset := offsets[i]
		padding := strings.repeat(" ", max_offset - offset)
		fmt.printfln("%s%s%s%s", space, line[:offset], padding, line[offset:])
	}
}

split_leading_space :: proc(s: string, pattern: regex.Regular_Expression) -> (string, string) {
	matches, ok := regex.match(pattern, s)
	defer regex.destroy_capture(matches)

	if ok {
		offset := matches.pos[0][1]
		return s[:offset], s[offset:]
	}

	return "", s
}
