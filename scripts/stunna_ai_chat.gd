extends CanvasLayer

const CONFIG := preload("res://scripts/stunna_ai_config.gd")

var request: HTTPRequest
var panel: PanelContainer
var transcript: RichTextLabel
var input: LineEdit
var send_button: Button
var status_label: Label

func _ready() -> void:
	_build_ui()

func _build_ui() -> void:
	var toggle := Button.new()
	toggle.text = "STUNNA AI"
	toggle.position = Vector2(16, 118)
	toggle.size = Vector2(150, 52)
	toggle.pressed.connect(_toggle_panel)
	add_child(toggle)

	panel = PanelContainer.new()
	panel.position = Vector2(16, 180)
	panel.size = Vector2( minf(460.0, get_viewport().get_visible_rect().size.x - 32.0), 330)
	panel.visible = false
	add_child(panel)

	var layout := VBoxContainer.new()
	panel.add_child(layout)
	var heading := Label.new()
	heading.text = "STUNNA AI • CITY ASSISTANT"
	layout.add_child(heading)

	transcript = RichTextLabel.new()
	transcript.bbcode_enabled = true
	transcript.fit_content = false
	transcript.size_flags_vertical = Control.SIZE_EXPAND_FILL
	transcript.text = "AI: Kumusta! Puwede akong tumulong tungkol sa STUNNA CITY."
	layout.add_child(transcript)

	status_label = Label.new()
	status_label.text = "Hindi pa konektado"
	layout.add_child(status_label)

	var row := HBoxContainer.new()
	layout.add_child(row)
	input = LineEdit.new()
	input.placeholder_text = "Magtanong sa STUNNA AI..."
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.text_submitted.connect(_on_text_submitted)
	row.add_child(input)
	send_button = Button.new()
	send_button.text = "Send"
	send_button.pressed.connect(_send_message)
	row.add_child(send_button)

	request = HTTPRequest.new()
	request.timeout = 30.0
	request.request_completed.connect(_on_request_completed)
	add_child(request)

func _toggle_panel() -> void:
	panel.visible = not panel.visible

func _on_text_submitted(_text: String) -> void:
	_send_message()

func _send_message() -> void:
	var message := input.text.strip_edges()
	if message.is_empty():
		return
	if CONFIG.CHAT_ENDPOINT.contains("YOUR-BACKEND-DOMAIN"):
		_append_line("[color=orange]SYSTEM:[/color] Backend URL muna ang kailangang i-set up.")
		return
	_append_line("[color=cyan]YOU:[/color] " + message)
	input.clear()
	send_button.disabled = true
	status_label.text = "STUNNA AI is thinking..."
	var payload := JSON.stringify({"message": message, "mode": "game"})
	var headers := PackedStringArray(["Content-Type: application/json"])
	var err := request.request(CONFIG.CHAT_ENDPOINT, headers, HTTPClient.METHOD_POST, payload)
	if err != OK:
		send_button.disabled = false
		status_label.text = "Hindi maipadala ang request."

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	send_button.disabled = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		status_label.text = "Connection error (" + str(response_code) + ")"
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if parsed is Dictionary and parsed.has("reply"):
		_append_line("[color=lightgreen]STUNNA AI:[/color] " + str(parsed["reply"]))
		status_label.text = "Connected"
	else:
		status_label.text = "Hindi mabasa ang server response."

func _append_line(line: String) -> void:
	transcript.append_text("\n\n" + line)
	transcript.scroll_to_line(transcript.get_line_count())
