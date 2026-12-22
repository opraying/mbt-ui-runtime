///|
/// The native component (custom view) contract every backend inherits from
/// `UiHostSession`, the only caller of `HostCustomViewSpec` hooks:
/// create / attach once, set_prop once per change, command, `setSize`
/// (`HostEvent::intrinsic_size_changed()`), destroy exactly once, and an
/// unregistered name renders an empty view with one diagnostic and its
/// commands are no-ops.

///|
priv struct Probe {
  calls : Map[String, Int32]
  size : Ref[(Double, Double)]
  frames : Array[(Double, Double)]
  emit : Ref[((@UiHostCore.HostEvent) -> Unit)?]
  destroyed : Array[Int32]
}

///|
fn Probe::bump(self : Probe, hook : String) -> Unit {
  self.calls[hook] = self.calls.get(hook).unwrap_or(0) + 1
}

///|
fn Probe::count(self : Probe, hook : String) -> Int32 {
  self.calls.get(hook).unwrap_or(0)
}

///|
fn probe_spec(
  ops : @HostDriverCore.HostOps[Int32],
  p : Probe,
  recycle~ : Bool = false,
) -> @UiHostCore.HostCustomViewSpec[Int32] {
  @UiHostCore.HostCustomViewSpec::make(
    create=fn() {
      p.bump("create")
      (ops.create_node)(Custom("probe"))
    },
    attach=fn(_n, emit) {
      p.bump("attach")
      p.emit.val = Some(emit)
    },
    set_prop=fn(_n, prop) { if prop is CustomProp(_, _) { p.bump("set_prop") } },
    unset_prop=fn(_n, _k) { p.bump("unset_prop") },
    measure_leaf=fn(_n, _w, _h) {
      p.bump("measure_leaf")
      p.size.val
    },
    set_frame=fn(_n, _x, _y, w, h) { p.frames.push((w, h)) },
    run_command=fn(_n, name, arg) {
      p.bump("run_command")
      match (name, arg) {
        ("seek", Num(t)) => Ok(Num(t * 2.0))
        _ => Err("unsupported \{name}")
      }
    },
    destroy=fn(n) { p.destroyed.push(n) },
    should_recycle?=if recycle { Some(fn(_n) { true }) } else { None },
    prepare_for_recycle?=if recycle {
      Some(fn(_n) { p.bump("prepare_for_recycle") })
    } else {
      None
    },
  )
}

///|
fn new_probe() -> Probe {
  {
    calls: Map([]),
    size: Ref((80.0, 24.0)),
    frames: [],
    emit: Ref(None),
    destroyed: [],
  }
}

///|
test "custom view contract: lifecycle, command, setSize, destroy once" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=400.0,
    viewport_h=300.0,
  )
  let ops = mock.host_ops()
  let session = @UiHost.UiHostSession::new(ops)
  let p = new_probe()
  session.define_view("probe", probe_spec(ops, p))
  let events : Array[String] = []
  let _ = session.add_global_event_sink(fn(_id, ev) { events.push("\{ev}") })

  session.begin_batch()
  let id = session.create_node(Custom("probe"))
  session.set_raw_prop(id, "src", Str("a.mp4"))
  // Intrinsic size on both axes (the root column stretches otherwise).
  session.set_class(id, "self-start")
  session.insert_before(session.root_node().id, id)
  session.end_batch()
  assert_eq(p.count("create"), 1)
  assert_eq(p.count("attach"), 1)
  // Each prop change reaches the view exactly once.
  assert_eq(p.count("set_prop"), 1)
  assert_true(p.count("measure_leaf") >= 1)
  assert_eq(p.frames.last(), Some((80.0, 24.0)))

  session.set_raw_prop(id, "src", Str("b.mp4"))
  session.flush()
  assert_eq(p.count("set_prop"), 2)
  session.remove_prop(id, "src")
  session.flush()
  assert_eq(p.count("unset_prop"), 1)

  // command: node-scoped run_command, errors propagate.
  assert_eq(session.run_op("seek", target_id=id, arg=Num(1.5)), Ok(Num(3.0)))
  assert_eq(session.run_op("eject", target_id=id), Err("unsupported eject"))

  // setSize: the reserved event re-measures and relayouts, and never reaches
  // guest listeners; ordinary custom events do.
  let emit = p.emit.val.unwrap()
  let measured = p.count("measure_leaf")
  p.size.val = (160.0, 90.0)
  emit(@UiHostCore.HostEvent::intrinsic_size_changed())
  assert_true(p.count("measure_leaf") > measured)
  assert_eq(p.frames.last(), Some((160.0, 90.0)))
  emit(Custom("ready", [Str("b.mp4")]))
  assert_eq(events, ["Custom(ready, 1)"])

  // destroy: exactly once on removal, never again on dispose.
  let host_node = session.host_node_of(id).unwrap()
  session.destroy_node(id)
  session.flush()
  assert_eq(p.destroyed, [host_node])
  let id2 = session.create_node(Custom("probe"))
  session.insert_before(session.root_node().id, id2)
  session.flush()
  let host_node2 = session.host_node_of(id2).unwrap()
  session.dispose()
  assert_eq(p.destroyed, [host_node, host_node2])
}

///|
test "custom view contract: should_recycle pools the view instead of destroying it" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=400.0,
    viewport_h=300.0,
  )
  let ops = mock.host_ops()
  let session = @UiHost.UiHostSession::new(ops)
  let p = new_probe()
  session.define_view("probe", probe_spec(ops, p, recycle=true))
  let id = session.create_node(Custom("probe"))
  session.insert_before(session.root_node().id, id)
  session.flush()
  session.destroy_node(id)
  session.flush()
  assert_eq(p.count("prepare_for_recycle"), 1)
  assert_eq(p.destroyed, [])
  // The pooled view is reused, not re-created, and re-attached.
  let id2 = session.create_node(Custom("probe"))
  session.insert_before(session.root_node().id, id2)
  session.flush()
  assert_eq(p.count("create"), 1)
  assert_eq(p.count("attach"), 2)
  session.dispose()
}

///|
test "custom view contract: unregistered name is an empty view, one diagnostic, no-op commands" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=400.0,
    viewport_h=300.0,
  )
  let session = @UiHost.UiHostSession::new(mock.host_ops())
  let diags : Array[String] = []
  session.set_diagnostic_handler(Some(fn(msg) { diags.push(msg) }))
  let a = session.create_node(Custom("missing"))
  let b = session.create_node(Custom("missing"))
  session.insert_before(session.root_node().id, a)
  session.insert_before(session.root_node().id, b)
  session.flush()
  assert_eq(diags.length(), 1)
  assert_true(diags[0].contains("ui:custom:missing"))
  assert_eq(mock.children_of(session.host_node_of(a).unwrap()), [])
  // No plugin command runs; the op falls through to session ops and built-in
  // host effects (the "unavailable is a no-op" convention), without failing.
  assert_true(session.run_op("play", target_id=a) is Ok(_))
  session.register_op("focus", fn(_tid, _arg) { Ok(Str("focused")) })
  assert_eq(session.run_op("focus", target_id=a), Ok(Str("focused")))
  // Registering the view later clears the diagnostic latch.
  session.define_view(
    "missing",
    @UiHostCore.HostCustomViewSpec::make(create=fn() {
      (mock.host_ops().create_node)(Custom("missing"))
    }),
  )
  session.insert_before(
    session.root_node().id,
    session.create_node(Custom("missing")),
  )
  session.flush()
  assert_eq(diags.length(), 1)
  session.dispose()
}

///|
test "command prop: each new value is one command, the first only counts" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=200.0,
    viewport_h=100.0,
  )
  let ops = mock.host_ops()
  let ran : Array[String] = []
  ops.custom_views["probe"] = @UiHostCore.HostCustomViewSpec::make(
    create=fn() { (ops.create_node)(Custom("probe")) },
    run_command=fn(_n, name, arg) {
      ran.push(
        match arg {
          Num(n) => "\{name} \{n}"
          Str(s) => "\{name} '\{s}'"
          Bool(b) => "\{name} \{b}"
          Bytes(_) => name
        },
      )
      Ok(Bool(true))
    },
  )
  let session = @UiHost.UiHostSession::new(ops)
  let view = session.create_node(Custom("probe"))
  let say = fn(wire : String) {
    session.set_raw_prop(view, "command", Str(wire))
  }
  say("0")
  session.insert_before(session.root_id(), view)
  session.flush()
  assert_eq(ran, [])
  say("1 seek 12.5")
  say("1 seek 12.5")
  say("2 go_back")
  say("3 eval_js a b")
  debug_inspect(
    ran,
    content=(
      #|["seek 12.5", "go_back true", "eval_js 'a b'"]
    ),
  )
  session.dispose()
}
