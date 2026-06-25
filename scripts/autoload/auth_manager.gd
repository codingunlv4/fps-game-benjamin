extends Node

signal login_succeeded(username: String)
signal login_failed(reason: String)
signal logged_out
signal register_succeeded(username: String)
signal register_failed(reason: String)

const ACCOUNTS_PATH := "user://accounts.json"
const SESSION_PATH := "user://session.json"

var current_username: String = ""
var is_logged_in: bool = false

func _ready() -> void:
	_ensure_accounts_file()
	_try_restore_session()


func register(username: String, password: String) -> bool:
	var clean_username := _sanitize_username(username)
	var error := _validate_username(clean_username)
	if error != "":
		register_failed.emit(error)
		return false
	error = _validate_password(password)
	if error != "":
		register_failed.emit(error)
		return false

	var accounts := _load_accounts()
	if accounts.has(clean_username):
		register_failed.emit("Username already exists.")
		return false

	var salt := _generate_salt()
	accounts[clean_username] = {
		"salt": salt,
		"password_hash": _hash_password(password, salt),
	}
	_save_accounts(accounts)
	register_succeeded.emit(clean_username)
	return login(clean_username, password)


func login(username: String, password: String) -> bool:
	var clean_username := _sanitize_username(username)
	var error := _validate_username(clean_username)
	if error != "":
		login_failed.emit(error)
		return false
	if password.is_empty():
		login_failed.emit("Password cannot be empty.")
		return false

	var accounts := _load_accounts()
	if not accounts.has(clean_username):
		login_failed.emit("Account not found.")
		return false

	var account: Dictionary = accounts[clean_username]
	var expected_hash: String = account.get("password_hash", "")
	var salt: String = account.get("salt", "")
	if _hash_password(password, salt) != expected_hash:
		login_failed.emit("Incorrect password.")
		return false

	current_username = clean_username
	is_logged_in = true
	_save_session()
	GameManager.load_user_progress(clean_username)
	login_succeeded.emit(clean_username)
	return true


func logout() -> void:
	if is_logged_in:
		GameManager.save_progress()
	GameManager.reset_session_state()
	current_username = ""
	is_logged_in = false
	_clear_session()
	logged_out.emit()
	get_tree().change_scene_to_file("res://scenes/ui/login_screen.tscn")


func get_username() -> String:
	return current_username


func _try_restore_session() -> void:
	if not FileAccess.file_exists(SESSION_PATH):
		return
	var file := FileAccess.open(SESSION_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var username := _sanitize_username(str(parsed.get("username", "")))
	if username.is_empty():
		return
	var accounts := _load_accounts()
	if not accounts.has(username):
		_clear_session()
		return
	current_username = username
	is_logged_in = true
	GameManager.load_user_progress(username)
	login_succeeded.emit(username)


func _save_session() -> void:
	var file := FileAccess.open(SESSION_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"username": current_username}))


func _clear_session() -> void:
	if FileAccess.file_exists(SESSION_PATH):
		DirAccess.remove_absolute(SESSION_PATH)


func _ensure_accounts_file() -> void:
	if FileAccess.file_exists(ACCOUNTS_PATH):
		return
	_save_accounts({})


func _load_accounts() -> Dictionary:
	if not FileAccess.file_exists(ACCOUNTS_PATH):
		return {}
	var file := FileAccess.open(ACCOUNTS_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed


func _save_accounts(accounts: Dictionary) -> void:
	var file := FileAccess.open(ACCOUNTS_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(accounts))


func _sanitize_username(username: String) -> String:
	return username.strip_edges().to_lower()


func _validate_username(username: String) -> String:
	if username.length() < 3:
		return "Username must be at least 3 characters."
	if username.length() > 20:
		return "Username must be 20 characters or fewer."
	var valid_chars := RegEx.new()
	valid_chars.compile("^[a-z0-9_]+$")
	if not valid_chars.search(username):
		return "Username can only use letters, numbers, and underscores."
	return ""


func _validate_password(password: String) -> String:
	if password.length() < 4:
		return "Password must be at least 4 characters."
	if password.length() > 64:
		return "Password must be 64 characters or fewer."
	return ""


func _generate_salt() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return "%d_%d" % [rng.randi(), Time.get_unix_time_from_system()]


func _hash_password(password: String, salt: String) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update((salt + password).to_utf8_buffer())
	return context.finish().hex_encode()
