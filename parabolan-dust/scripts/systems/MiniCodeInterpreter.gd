class_name MiniCodeInterpreter
extends RefCounted

## Built-in sandboxed Python & C++ mini-interpreter for the Parabolan Dust terminal.
## Supports variables, arithmetic/logic/strings/lists, print/cout, if/else, while, and for loops
## with a 5000-step guard so infinite loops never freeze the game.

const MAX_STEPS := 5000

var env: Dictionary = {}
var _output: Array[String] = []
var _steps: int = 0
var _error: String = ""

func reset_env() -> void:
	env.clear()

func run_python(source: String) -> Dictionary:
	_output.clear()
	_steps = 0
	_error = ""
	var code := source.strip_edges()
	if code.is_empty():
		return {"ok": false, "lines": ["[color=yellow]usage: py <code>  (e.g. py x=5; for i in range(x): print(i*i)) | py reset[/color]"]}
	if code.to_lower() == "reset":
		reset_env()
		return {"ok": true, "lines": ["[color=aqua][py] environment cleared.[/color]"]}
	_exec_py_block(code)
	if not _error.is_empty():
		return {"ok": false, "lines": ["[color=red][py error] %s[/color]" % _error]}
	if _output.is_empty():
		return {"ok": true, "lines": ["[color=gray][py] ok[/color]"]}
	return {"ok": true, "lines": _output.duplicate()}

func run_cpp(source: String) -> Dictionary:
	_output.clear()
	_steps = 0
	_error = ""
	var code := source.strip_edges()
	if code.is_empty():
		return {"ok": false, "lines": ["[color=yellow]usage: cpp <code>  (e.g. cpp int s=0; for(int i=1;i<=5;i++){s=s+i;} cout<<s<<endl;) | cpp reset[/color]"]}
	if code.to_lower() == "reset":
		reset_env()
		return {"ok": true, "lines": ["[color=aqua][cpp] environment cleared.[/color]"]}
	_exec_cpp_block(code)
	if not _error.is_empty():
		return {"ok": false, "lines": ["[color=red][cpp error] %s[/color]" % _error]}
	if _output.is_empty():
		return {"ok": true, "lines": ["[color=gray][cpp] ok[/color]"]}
	return {"ok": true, "lines": _output.duplicate()}

func _tick_step() -> bool:
	_steps += 1
	if _steps > MAX_STEPS:
		_error = "Execution limit (%d steps) exceeded (possible infinite loop)." % MAX_STEPS
		return false
	return true

# --- PYTHON EXECUTOR ---

func _exec_py_block(code: String) -> void:
	var stmts := _split_top_level(code, ";")
	var i := 0
	while i < stmts.size() and _error.is_empty():
		if not _tick_step():
			return
		var st := stmts[i].strip_edges()
		if st.is_empty():
			i += 1
			continue
		if st.begins_with("for "):
			_exec_py_for(st)
		elif st.begins_with("while "):
			_exec_py_while(st)
		elif st.begins_with("if "):
			_exec_py_if(st)
		else:
			_exec_py_simple(st)
		i += 1

func _exec_py_for(st: String) -> void:
	# for <var> in <iterable>: <body>
	var colon := _find_top_level_char(st, ":")
	if colon < 0:
		_error = "Missing ':' in for loop: %s" % st
		return
	var header := st.substr(4, colon - 4).strip_edges()
	var body := st.substr(colon + 1).strip_edges()
	var in_idx := header.find(" in ")
	if in_idx < 0:
		_error = "Invalid for header: %s" % header
		return
	var var_name := header.substr(0, in_idx).strip_edges()
	var iter_expr := header.substr(in_idx + 4).strip_edges()
	var iter_val = _eval_expr(iter_expr)
	if not _error.is_empty():
		return
	if typeof(iter_val) != TYPE_ARRAY:
		_error = "For-loop target is not iterable: %s" % iter_expr
		return
	for item in iter_val:
		if not _tick_step():
			return
		env[var_name] = item
		_exec_py_block(body)
		if not _error.is_empty():
			return

func _exec_py_while(st: String) -> void:
	var colon := _find_top_level_char(st, ":")
	if colon < 0:
		_error = "Missing ':' in while loop: %s" % st
		return
	var cond_expr := st.substr(6, colon - 6).strip_edges()
	var body := st.substr(colon + 1).strip_edges()
	while _is_truthy(_eval_expr(cond_expr)):
		if not _error.is_empty() or not _tick_step():
			return
		_exec_py_block(body)
		if not _error.is_empty():
			return

func _exec_py_if(st: String) -> void:
	var colon := _find_top_level_char(st, ":")
	if colon < 0:
		_error = "Missing ':' in if statement: %s" % st
		return
	var cond_expr := st.substr(3, colon - 3).strip_edges()
	var rest := st.substr(colon + 1).strip_edges()
	var else_idx := rest.find(" else:")
	var then_body := rest.substr(0, else_idx).strip_edges() if else_idx >= 0 else rest
	var else_body := rest.substr(else_idx + 6).strip_edges() if else_idx >= 0 else ""
	if _is_truthy(_eval_expr(cond_expr)):
		if _error.is_empty():
			_exec_py_block(then_body)
	elif not else_body.is_empty() and _error.is_empty():
		_exec_py_block(else_body)

func _exec_py_simple(st: String) -> void:
	if st.begins_with("print(") and st.ends_with(")"):
		var inner := st.substr(6, st.length() - 7)
		var arg_strs := _split_top_level(inner, ",")
		var parts: Array[String] = []
		for a in arg_strs:
			var t := a.strip_edges()
			if t.is_empty():
				continue
			var v = _eval_expr(t)
			if not _error.is_empty():
				return
			parts.append(str(v))
		_output.append("[color=lime]%s[/color]" % " ".join(parts))
		return

	# Compound assignments (+=, -=, *=)
	for op in ["+=", "-=", "*="]:
		var idx := st.find(op)
		if idx > 0:
			var lhs := st.substr(0, idx).strip_edges()
			var rhs := st.substr(idx + 2).strip_edges()
			var rv = _eval_expr(rhs)
			if not _error.is_empty():
				return
			var cur = env.get(lhs, 0)
			if op == "+=": env[lhs] = cur + rv
			elif op == "-=": env[lhs] = cur - rv
			elif op == "*=": env[lhs] = cur * rv
			return

	# Simple assignment (avoid ==, !=, <=, >=)
	var eq_idx := _find_assignment_eq(st)
	if eq_idx > 0:
		var lhs := st.substr(0, eq_idx).strip_edges()
		var rhs := st.substr(eq_idx + 1).strip_edges()
		var val = _eval_expr(rhs)
		if _error.is_empty():
			env[lhs] = val
		return

	# Bare expression -> evaluate and print result if non-null
	var res = _eval_expr(st)
	if _error.is_empty() and res != null:
		_output.append("[color=aqua]=> %s[/color]" % str(res))

# --- C++ EXECUTOR ---

func _exec_cpp_block(code: String) -> void:
	var stmts := _split_cpp_statements(code)
	for raw_st in stmts:
		if not _error.is_empty() or not _tick_step():
			return
		var st := raw_st.strip_edges()
		if st.is_empty():
			continue
		if st.begins_with("for"):
			_exec_cpp_for(st)
		elif st.begins_with("while"):
			_exec_cpp_while(st)
		elif st.begins_with("if"):
			_exec_cpp_if(st)
		else:
			_exec_cpp_simple(st)

func _extract_paren_and_body(st: String) -> Dictionary:
	var p_open := st.find("(")
	if p_open < 0:
		return {}
	var depth := 0
	var p_close := -1
	for i in range(p_open, st.length()):
		var ch := st.substr(i, 1)
		if ch == "(": depth += 1
		elif ch == ")":
			depth -= 1
			if depth == 0:
				p_close = i
				break
	if p_close < 0:
		return {}
	var header := st.substr(p_open + 1, p_close - p_open - 1).strip_edges()
	var body := st.substr(p_close + 1).strip_edges()
	if body.begins_with("{") and body.ends_with("}"):
		body = body.substr(1, body.length() - 2).strip_edges()
	return {"header": header, "body": body}

func _exec_cpp_for(st: String) -> void:
	var parsed := _extract_paren_and_body(st)
	if parsed.is_empty():
		_error = "Invalid C++ for syntax: %s" % st
		return
	var parts := _split_top_level(str(parsed["header"]), ";")
	if parts.size() != 3:
		_error = "C++ for requires (init; cond; step): %s" % str(parsed["header"])
		return
	if not parts[0].strip_edges().is_empty():
		_exec_cpp_simple(parts[0].strip_edges())
	var cond_str := parts[1].strip_edges()
	var step_str := parts[2].strip_edges()
	var body := str(parsed["body"])
	while _error.is_empty() and (cond_str.is_empty() or _is_truthy(_eval_expr(cond_str))):
		if not _tick_step():
			return
		_exec_cpp_block(body)
		if not _error.is_empty():
			return
		if not step_str.is_empty():
			_exec_cpp_simple(step_str)

func _exec_cpp_while(st: String) -> void:
	var parsed := _extract_paren_and_body(st)
	if parsed.is_empty():
		_error = "Invalid C++ while syntax: %s" % st
		return
	var cond_str := str(parsed["header"])
	var body := str(parsed["body"])
	while _error.is_empty() and _is_truthy(_eval_expr(cond_str)):
		if not _tick_step():
			return
		_exec_cpp_block(body)

func _exec_cpp_if(st: String) -> void:
	var parsed := _extract_paren_and_body(st)
	if parsed.is_empty():
		_error = "Invalid C++ if syntax: %s" % st
		return
	if _is_truthy(_eval_expr(str(parsed["header"]))) and _error.is_empty():
		_exec_cpp_block(str(parsed["body"]))

func _exec_cpp_simple(st: String) -> void:
	var s := st.strip_edges()
	if s.ends_with(";"):
		s = s.substr(0, s.length() - 1).strip_edges()
	if s.is_empty():
		return
	# Handle cout / std::cout
	if s.begins_with("std::cout") or s.begins_with("cout"):
		var after := s.substr(9) if s.begins_with("std::cout") else s.substr(4)
		var chunks := after.split("<<", false)
		var out_str := ""
		for ch in chunks:
			var t := ch.strip_edges()
			if t == "endl" or t == "std::endl":
				continue
			var v = _eval_expr(t)
			if not _error.is_empty():
				return
			out_str += str(v)
		_output.append("[color=lime]%s[/color]" % out_str)
		return
	# Handle i++ / i--
	if s.ends_with("++"):
		var vn := s.substr(0, s.length() - 2).strip_edges()
		env[vn] = env.get(vn, 0) + 1
		return
	if s.ends_with("--"):
		var vn := s.substr(0, s.length() - 2).strip_edges()
		env[vn] = env.get(vn, 0) - 1
		return
	# Strip C++ type prefix (int, float, double, string, std::string, auto, bool)
	for prefix in ["std::string ", "string ", "double ", "float ", "bool ", "auto ", "int "]:
		if s.begins_with(prefix):
			s = s.substr(prefix.length()).strip_edges()
			break
	_exec_py_simple(s)

# --- SHARED EXPRESSION EVALUATOR ---

func _eval_expr(raw: String) -> Variant:
	var s := raw.strip_edges()
	if s.is_empty():
		return null
	# Handle range(...) built-in
	if s.begins_with("range(") and s.ends_with(")"):
		var inner := s.substr(6, s.length() - 7)
		var args := _split_top_level(inner, ",")
		var start_v := 0
		var end_v := 0
		var step_v := 1
		if args.size() == 1:
			end_v = int(_eval_expr(args[0]))
		elif args.size() == 2:
			start_v = int(_eval_expr(args[0]))
			end_v = int(_eval_expr(args[1]))
		elif args.size() >= 3:
			start_v = int(_eval_expr(args[0]))
			end_v = int(_eval_expr(args[1]))
			step_v = int(_eval_expr(args[2]))
		if step_v == 0:
			_error = "range() step cannot be 0"
			return []
		var arr: Array = []
		var cur := start_v
		while (step_v > 0 and cur < end_v) or (step_v < 0 and cur > end_v):
			arr.append(cur)
			cur += step_v
			if arr.size() > 2000:
				_error = "range() exceeded 2000 elements"
				break
		return arr

	# Handle len(...), abs(...), sum(...), int(...), str(...)
	for fn in ["len(", "abs(", "sum(", "int(", "str("]:
		if s.begins_with(fn) and s.ends_with(")"):
			var arg_v = _eval_expr(s.substr(fn.length(), s.length() - fn.length() - 1))
			if not _error.is_empty():
				return null
			match fn:
				"len(": return arg_v.size() if typeof(arg_v) == TYPE_ARRAY else str(arg_v).length()
				"abs(": return abs(arg_v)
				"int(": return int(arg_v)
				"str(": return str(arg_v)
				"sum(":
					if typeof(arg_v) == TYPE_ARRAY:
						var total := 0.0
						for x in arg_v:
							total += float(x)
						return int(total) if total == floor(total) else total
					return arg_v

	# Use Godot's built-in Expression evaluator with our sandboxed env dictionary!
	var norm := s.replace("&&", " and ").replace("||", " or ").replace("True", "true").replace("False", "false")
	var expr := Expression.new()
	var var_names := PackedStringArray()
	var var_vals: Array = []
	for k in env.keys():
		var_names.append(str(k))
		var_vals.append(env[k])
	var err := expr.parse(norm, var_names)
	if err != OK:
		_error = "Syntax error in '%s': %s" % [s, expr.get_error_text()]
		return null
	var result = expr.execute(var_vals, null, false)
	if expr.has_execute_failed():
		_error = "Runtime error in '%s'" % s
		return null
	return result

func _is_truthy(v: Variant) -> bool:
	if v == null:
		return false
	match typeof(v):
		TYPE_BOOL: return v
		TYPE_INT: return v != 0
		TYPE_FLOAT: return absf(v) > 0.000001
		TYPE_STRING: return not str(v).is_empty()
		TYPE_ARRAY: return not (v as Array).is_empty()
		_: return true

func _find_top_level_char(s: String, target: String) -> int:
	var depth := 0
	var in_str := ""
	for i in range(s.length()):
		var ch := s.substr(i, 1)
		if not in_str.is_empty():
			if ch == in_str:
				in_str = ""
			continue
		if ch == "\"" or ch == "'":
			in_str = ch
		elif ch in ["(", "[", "{"]:
			depth += 1
		elif ch in [")", "]", "}"]:
			depth = maxi(0, depth - 1)
		elif depth == 0 and ch == target:
			return i
	return -1

func _find_assignment_eq(s: String) -> int:
	var depth := 0
	var in_str := ""
	for i in range(s.length()):
		var ch := s.substr(i, 1)
		if not in_str.is_empty():
			if ch == in_str:
				in_str = ""
			continue
		if ch == "\"" or ch == "'":
			in_str = ch
		elif ch in ["(", "[", "{"]:
			depth += 1
		elif ch in [")", "]", "}"]:
			depth = maxi(0, depth - 1)
		elif depth == 0 and ch == "=":
			var prev := s.substr(i - 1, 1) if i > 0 else ""
			var nxt := s.substr(i + 1, 1) if i + 1 < s.length() else ""
			if prev in ["=", "!", "<", ">"] or nxt == "=":
				continue
			return i
	return -1

func _split_top_level(s: String, delim: String) -> Array[String]:
	var out: Array[String] = []
	var depth := 0
	var in_str := ""
	var start := 0
	for i in range(s.length()):
		var ch := s.substr(i, 1)
		if not in_str.is_empty():
			if ch == in_str:
				in_str = ""
			continue
		if ch == "\"" or ch == "'":
			in_str = ch
		elif ch in ["(", "[", "{"]:
			depth += 1
		elif ch in [")", "]", "}"]:
			depth = maxi(0, depth - 1)
		elif depth == 0 and ch == delim:
			out.append(s.substr(start, i - start))
			start = i + 1
	out.append(s.substr(start))
	return out

func _split_cpp_statements(code: String) -> Array[String]:
	var out: Array[String] = []
	var p_depth := 0
	var b_depth := 0
	var in_str := ""
	var start := 0
	for i in range(code.length()):
		var ch := code.substr(i, 1)
		if not in_str.is_empty():
			if ch == in_str:
				in_str = ""
			continue
		if ch == "\"" or ch == "'":
			in_str = ch
		elif ch == "(":
			p_depth += 1
		elif ch == ")":
			p_depth = maxi(0, p_depth - 1)
		elif ch == "{":
			b_depth += 1
		elif ch == "}":
			b_depth = maxi(0, b_depth - 1)
			if p_depth == 0 and b_depth == 0:
				out.append(code.substr(start, i - start + 1))
				start = i + 1
		elif p_depth == 0 and b_depth == 0 and ch == ";":
			out.append(code.substr(start, i - start + 1))
			start = i + 1
	var tail := code.substr(start).strip_edges()
	if not tail.is_empty():
		out.append(tail)
	return out
