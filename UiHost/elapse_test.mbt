///|
test "elapse_ms: one event after that long, zero stops, a new value starts anew" {
  let frames : Array[(Double) -> Unit] = []
  let now = Ref(0L)
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=200.0,
    viewport_h=100.0,
  )
  let ops = mock.host_ops_with(schedule_frame=fn(cb) { frames.push(cb) })
  let session = @UiHost.UiHostSession::new(ops, clock_us=fn() { now.val })
  let seen = Ref(0)
  let view = session.create_node(VStack)
  session.set_event_listener(
    view,
    has_events=true,
    Some(fn(ev) { if ev is Custom("elapse", _) { seen.val += 1 } }),
  )
  session.insert_before(session.root_id(), view)
  let wait = fn(ms : Double) {
    session.set_prop(view, CustomProp("elapse_ms", Num(ms)))
    session.flush()
  }
  let advance = fn(ms : Int64) {
    now.val += ms * 1000L
    let due = frames.copy()
    frames.clear()
    for f in due {
      f(0.0)
    }
  }
  wait(500.0)
  advance(300L)
  // Held under the pointer.
  wait(0.0)
  advance(1000L)
  assert_eq(seen.val, 0)
  wait(500.0)
  advance(300L)
  assert_eq(seen.val, 0)
  advance(300L)
  assert_eq(seen.val, 1)
  // Once only, and the frames stop.
  advance(1000L)
  advance(1000L)
  assert_eq(seen.val, 1)
  assert_true(frames.is_empty())
  wait(300.0)
  session.destroy_node(view)
  advance(400L)
  assert_eq(seen.val, 1)
  session.dispose()
}
