///|
test "hover_delay: rest opens, early leave reports nothing, next hover is warm" {
  let frames : Array[(Double) -> Unit] = []
  let now = Ref(0L)
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=200.0,
    viewport_h=100.0,
  )
  let ops = mock.host_ops_with(schedule_frame=fn(cb) { frames.push(cb) })
  let session = @UiHost.UiHostSession::new(ops, clock_us=fn() { now.val })
  let seen : Array[Bool] = []
  session.begin_batch()
  let row = session.create_node(HStack)
  session.set_prop(row, TestId("row"))
  session.set_prop(row, HoverEnabled(true))
  session.set_prop(row, CustomProp("hover_delay", Num(400.0)))
  session.set_event_listener(
    row,
    has_events=true,
    Some(fn(ev) { if ev is Hover(on) { seen.push(on) } }),
  )
  session.insert_before(session.root_id(), row)
  session.end_batch()
  let host_row = mock.node_by_testid("row").unwrap()
  let hover = fn(on : Bool) { mock.hover(host_row, on) }
  let advance = fn(ms : Int64) {
    now.val += ms * 1000L
    let due = frames.copy()
    frames.clear()
    for f in due {
      f(0.0)
    }
  }

  // Passing by: nothing is reported.
  hover(true)
  advance(200L)
  hover(false)
  advance(400L)
  assert_eq(seen, [])

  // Resting opens after the delay.
  hover(true)
  advance(200L)
  assert_eq(seen, [])
  advance(250L)
  assert_eq(seen, [true])
  hover(false)
  assert_eq(seen, [true, false])

  // Coming back right away skips the wait.
  now.val += 100000L
  hover(true)
  assert_eq(seen, [true, false, true])
}

///|
test "hover_delay: works on a host that owns its frame loop" {
  let now = Ref(0L)
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=200.0,
    viewport_h=100.0,
  )
  // Such a host takes the request as a wake-up and never calls back.
  let ops = mock.host_ops_with(schedule_frame=fn(_cb) { () })
  let session = @UiHost.UiHostSession::new(ops, clock_us=fn() { now.val })
  let seen : Array[Bool] = []
  session.begin_batch()
  let row = session.create_node(HStack)
  session.set_prop(row, TestId("row"))
  session.set_prop(row, HoverEnabled(true))
  session.set_prop(row, CustomProp("hover_delay", Num(400.0)))
  session.set_event_listener(
    row,
    has_events=true,
    Some(fn(ev) { if ev is Hover(on) { seen.push(on) } }),
  )
  session.insert_before(session.root_id(), row)
  session.end_batch()
  mock.hover(mock.node_by_testid("row").unwrap(), true)
  assert_true(session.has_active_animations())
  now.val = 200000L
  ignore(session.advance_frame_ms(16.0))
  assert_eq(seen, [])
  now.val = 450000L
  ignore(session.advance_frame_ms(16.0))
  assert_eq(seen, [true])
  assert_false(session.has_active_animations())
}
