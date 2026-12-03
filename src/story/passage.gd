## The sentences a stretch's passage has said, so two beats of one passage do not say the
## same sentence: the spoken form names no rival, so two rivals' beats can read alike.
extends RefCounted


## The sentences of a line, each with its end mark: "They won. The land was theirs." gives
## "They won." and "The land was theirs.".
static func sentences_of(line: String) -> Array:
	var marked := RegEx.create_from_string("([.!?])\\s+").sub(line, "$1\n", true)
	return Array(marked.strip_edges().split("\n", false))


## The indices of the lines that say no sentence in said.
static func unsaid(lines: Array, said: Dictionary) -> Array:
	return range(lines.size()).filter(
		func(i: int) -> bool:
			return sentences_of(lines[i]).all(func(s: String) -> bool: return not said.has(s))
	)


## Adds the sentences of the line to said.
static func note_said(line: String, said: Dictionary) -> void:
	for sentence: String in sentences_of(line):
		said[sentence] = true
