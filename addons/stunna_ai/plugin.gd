@tool
extends EditorPlugin

const CONFIG_PATH := "res://scripts/stunna_ai_config.gd"

var dock: VBoxContainer
var transcript: RichTextLabel
var input: LineEdit
var request: HTTPRequest
var send_button: Button

func _enter_tree() -> void:
	dock = VBoxContainer.new()
	dock.name = "STUNNA AI"
	var title := Label.new()
	title.text = "STUNNA AI • Developer Assistant"
	dock.add_child(title)
	transcript = RichTextLabel.new()
	transcript.bbcode_enabled = true
	transcript.custom_minimum_size = Vector2(260, 260)
	transcript.size_flags_vertical = Control.SIZE_EXPAND_FILL
	transcript.text = "STUNNA AI ready. Ask about GDScript, scenes, or debugging."
	dock.add_child(transcript)
	input = LineEdit.new()
	input.placeholder_text = "Ask a Godot question..."
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.text_submitted.connect(_send_message)
	dock.add_child(input)
	send_button = Button.new()
	send_button.text = "Send"
	send_button.pressed.connect(func(): _send_message(input.text))
	dock.add_child(send_button)
	request = HTTPRequest.new()
	request.timeout = 30.0
	request.request_completed.connect(_on_request_completed)
	dock.add_child(request)
	add_control_to_dock(DOCK_SLOT_RIGHT_UL, dock)

func _exit_tree() -> void:
	remove_control_from_docks(dock)
	dock.queue_free()

func _send_message(message: String) -> void:
	message = message.strip_edges()
	if message.is_empty():
		return
	var endpoint := _get_endpoint()
	if endpoint.contains("YOUR-BACKEND-DOMAIN"):
		transcript.append_text("\n[color=orange]SYSTEM:[/color] Set the backend URL in scripts/stunna_ai_config.gd first.")
		return
	transcript.append_text("\n[color=cyan]YOU:[/color] " + message)
	input.clear()
	send_button.disabled = true
	var payload := JSON.stringify({"message": message, "mode": "editor"})
	var err := request.request(endpoint, PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, payload)
	if err != OK:
		send_button.disabled = false
		transcript.append_text("\n[color=red]Could not send request.[/color]")

func _get_endpoint() -> String:
	if not FileAccess.file_exists(CONFIG_PATH):
		return "https://YOUR-BACKEND-DOMAIN/chat"
	var config_script = load(CONFIG_PATH)
	if config_script != null:
		return config_script.CHAT_ENDPOINT
	return "https://YOUR-BACKEND-DOMAIN/chat"

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	send_button.disabled = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		transcript.append_text("\n[color=red]Server error: " + str(response_code) + "[/color]")
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if parsed is Dictionary and parsed.has("reply"):
		transcript.append_text("\n[color=lightgreen]STUNNA AI:[/color] " + str(parsed["reply"]))
	else:
		transcript.append_text("\n[color=red]Invalid server response.[/color]")
