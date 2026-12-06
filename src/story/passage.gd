## The sentences a stretch's passage has said, so two beats of one passage do not say the
## same sentence: the spoken form names no rival, so two rivals' beats can read alike.
extends RefCounted

## The end of a sentence: a mark, then a space or the end of the text.
const SENTENCE_END := "[.!?](\\s|$)"

## SENTENCE_END compiled once: the narration counts sentences for every subject it tells.
static var _sentence_end: RegEx


## The sentences of a line, each with its end mark: "They won. The land was theirs." gives
## "They won." and "The land was theirs.".
static func sentences_of(line: String) -> Array:
	var marked := RegEx.create_from_string("([.!?])\\s+").sub(line, "$1\n", true)
	return Array(marked.strip_edges().split("\n", false))


## How many sentences the text has.
static func count(text: String) -> int:
	if _sentence_end == null:
		_sentence_end = RegEx.create_from_string(SENTENCE_END)
	return _sentence_end.search_all(text).size()


## The indices of the lines that say no sentence in said.
static func unsaid(lines: Array, said: Dictionary) -> Array:
	return range(lines.size()).filter(
		func(i: int) -> bool:
			return sentences_of(lines[i]).all(func(s: String) -> bool: return not said.has(s))
	)


## Adds the sentences of the line to said, and gives back those it had not said yet, or ""
## when it had said them all. Seed 141 said "The other kind kept its distance." twice in a
## stretch: two rivals held their side, and every spoken line of that case ends with it.
static func say(line: String, said: Dictionary) -> String:
	var fresh: Array = sentences_of(line).filter(func(s: String) -> bool: return not said.has(s))
	for sentence: String in fresh:
		said[sentence] = true
	return " ".join(fresh)
