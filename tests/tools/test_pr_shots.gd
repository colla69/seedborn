extends "res://tests/test_case.gd"

const SCRIPT_PATH := "res://scripts/pr_shots.sh"


## The second run for a pull request finds its branch and adds a commit on top. It once
## fetched into an empty temporary index file, which git reads as broken, so it started a
## new branch and the push was refused.
func test_a_second_run_for_the_same_pull_request_adds_to_its_branch() -> void:
	var dir := OS.get_temp_dir().path_join("pr_shots_test_%d" % Time.get_ticks_usec())
	var script := ProjectSettings.globalize_path(SCRIPT_PATH)
	var setup := (
		"set -e; mkdir -p '{dir}/repo/scripts'; cd '{dir}'; git init -q --bare origin.git;"
		+ " cd repo; git init -q; git config user.name test; git config user.email test@example.invalid;"
		+ " git remote add origin '{dir}/origin.git';"
		+ " cp '{script}' scripts/; printf one > a.png; printf two > b.png"
	)
	assert_eq(_bash(setup.format({"dir": dir, "script": script})), 0)
	var run := "cd '%s/repo' && ./scripts/pr_shots.sh 7 %s"
	assert_eq(_bash(run % [dir, "a.png"]), 0, "first run")
	assert_eq(_bash(run % [dir, "b.png"]), 0, "second run")
	var count := "test $(git -C '%s/origin.git' rev-list --count shots/pr-7) = 2"
	assert_eq(_bash(count % dir), 0, "the branch holds both commits")
	_bash("rm -rf '%s'" % dir)


func _bash(command: String) -> int:
	var output: Array = []
	var code := OS.execute("bash", ["-c", command + " 2>&1"], output)
	if code != 0:
		printerr("".join(output))
	return code
