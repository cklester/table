-- Tables with lines and colours for the terminal. See README.md.
namespace table

include std/data.e as data
include std/error.e
include std/sequence.e
include std/text.e
include std/unicode.e
include ansi/ansi.e
include csv/csv.e

-- For each border: the line above, the one under the names and the one below, each with
-- its left end, its line, its crossing and its right end; and what is between fields
constant BORDERS = {
	{"line", "┌─┬┐", "├─┼┤", "└─┴┘", "│"},
	{"round", "╭─┬╮", "├─┼┤", "╰─┴╯", "│"},
	{"ascii", "+-++", "+-++", "+-++", "|"},
	{"none", "", "", "", ""}
}

constant OPTIONS = {"border", "header", "align", "styles", "header_style", "border_style", "max"}

function as_lines(object field)
	if integer(field) then
		return {sprintf("%d", field)}
	elsif atom(field) then
		return {sprintf("%.10g", field)}
	elsif neu:map(field) then
		crash("table: a field is a map, and should be text or a number")
	end if
	return split(without_tabs(field), '\n')
end function

-- Tabs would spoil the columns
function without_tabs(sequence s)
	sequence result = ""
	for c in s do
		if c = '\t' then
			result &= "    "
		elsif c != '\r' then
			result &= c
		end if
	end for
	return result
end function

-- The lines of a field, none of them wider than most (0: any width)
function lines_of(object field, integer most)
	sequence lines = as_lines(field)
	if most then
		for i, line in lines do
			if ansi:width(line) > most then
				lines[i] = cut(line, most)
			end if
		end for
	end if
	return lines
end function

-- The start of a line, with … for the rest. It loses its colours.
function cut(sequence line, integer most)
	sequence result = ""
	integer columns = 0
	for character in characters(ansi:strip(line)) do
		integer more = ansi:width(character)
		if columns + more > most - 1 then
			exit
		end if
		result &= character
		columns += more
	end for
	return result & "…"
end function

function is_numeric(object field)
	if atom(field) then
		return 1
	end if
	field = trim(ansi:strip(field))
	integer digits = 0
	for i, c in field do
		if c >= '0' and c <= '9' then
			digits += 1
		elsif not find(c, ".,%") and not (i = 1 and find(c, "+-")) then
			return 0
		end if
	end for
	return digits > 0
end function

-- Maps as rows, with the names of the columns first
function rows_of(sequence rows)
	if length(rows) = 0 or not neu:map(rows[1]) then
		return rows
	end if
	map seen = {=>}
	for m in rows do
		for key => value in m do
			seen[key] = 1
		end for
	end for
	sequence names = data:keys(seen), result = {names}
	for m in rows do
		sequence row = {}
		for name in names do
			row = append(row, data:get(m, name, ""))
		end for
		result = append(result, row)
	end for
	return result
end function

function styled(sequence s, sequence words)
	if length(words) then
		return ansi:style(s, words)
	end if
	return s
end function

-- A table as text. rows is a list of rows, which are lists of text and numbers, or a
-- list of maps. The first row has the names of the columns. README.md has the options.
public function text(sequence rows, neu:map options = {=>})
	for key in data:keys(options) do
		if not find(key, OPTIONS) then
			crash("table: there is no option \"%s\"", {key})
		end if
	end for
	integer header = data:get(options, "header", 1) != 0, most = data:get(options, "max", 0)
	sequence align = data:get(options, "align", ""), styles = data:get(options, "styles", {}),
		header_style = data:get(options, "header_style", "bold"),
		border_style = data:get(options, "border_style", "gray"),
		border = data:get(options, "border", "line"), signs = {}
	for b in BORDERS do
		if equal(b[1], border) then
			signs = b[2..$]
		end if
	end for
	if length(signs) = 0 then
		crash("table: there is no border \"%s\"", {border})
	end if
	for c in align do
		if not find(c, "lrc ") then
			crash("table: \"align\" has 'l', 'r', 'c' or a space for each column")
		end if
	end for
	if most < 0 then
		crash("table: \"max\" cannot be negative")
	end if

	integer from_maps = 0
	if length(rows) and neu:map(rows[1]) then
		from_maps = 1
	end if
	rows = rows_of(rows)
	if from_maps and not header then
		rows = rows[2..$]
	end if

	-- what goes where, and how wide it is
	sequence widths = {}, numeric = {}, cells = {}
	for r, row in rows do
		sequence line = {}
		for c, field in row do
			if c > length(widths) then
				widths &= 0
				numeric &= -1 -- not known yet
			end if
			sequence lines = lines_of(field, most)
			for one in lines do
				integer w = ansi:width(one)
				if w > widths[c] then
					widths[c] = w
				end if
			end for
			if (r > 1 or not header) and not equal(field, "") and numeric[c] then
				numeric[c] = is_numeric(field)
			end if
			line = append(line, lines)
		end for
		cells = append(cells, line)
	end for
	if length(widths) = 0 then
		return ""
	end if
	for c = 1 to length(widths) do
		if c > length(align) then
			align &= ' '
		end if
		if align[c] = ' ' then
			if numeric[c] = 1 then
				align[c] = 'r'
			else
				align[c] = 'l'
			end if
		end if
	end for

	sequence result = ""
	sequence edge = ""
	integer lined = length(signs[1]) > 0
	if lined then
		edge = styled(signs[4], border_style)
		result = rule(signs[1], widths, border_style)
	end if
	for r, row in cells do
		integer height = 1
		for lines in row do
			if length(lines) > height then
				height = length(lines)
			end if
		end for
		for h = 1 to height do
			sequence line = ""
			for c, w in widths do
				sequence one = "", words = ""
				if c <= length(row) and h <= length(row[c]) then
					one = row[c][h]
				end if
				if r = 1 and header then
					words = header_style
				elsif c <= length(styles) then
					words = styles[c]
				end if
				one = ansi:pad(styled(one, words), w, align[c])
				if lined then
					line &= edge & " " & one & " "
				else
					if c > 1 then
						line &= "  "
					end if
					line &= one
				end if
			end for
			if lined then
				line &= edge
			else
				line = trim_tail(line, " ")
			end if
			result &= line & "\n"
		end for
		if r = 1 and header and lined and length(cells) > 1 then
			result &= rule(signs[2], widths, border_style)
		end if
	end for
	if lined then
		result &= rule(signs[3], widths, border_style)
	end if
	return result
end function

function rule(sequence signs, sequence widths, sequence words)
	string line = ""
	for c, w in widths do
		if c = 1 then
			line &= signs[1]
		else
			line &= signs[3]
		end if
		line &= repeat(signs[2], w + 2)
	end for
	return styled(line & signs[4], words) & "\n"
end function

-- Shows a table on the screen
public procedure show(sequence rows, neu:map options = {=>})
	puts(1, text(rows, options))
end procedure

-- Shows a CSV file as a table. Returns 1, or 0 if the file cannot be read.
public function show_file(sequence name, neu:map options = {=>}, integer sep = ',')
	object rows = csv:read(name, sep)
	if atom(rows) then
		return 0
	end if
	show(rows, options)
	return 1
end function
