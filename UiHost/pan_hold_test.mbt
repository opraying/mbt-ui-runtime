///|
test "pan_hold: once the pointer rests, again after it moved on" {
  let frames : Array[(Double) -> Unit] = []
  let now = Ref(0L)
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=200.0,
    viewport_h=200.0,
  )
  let ops = mock.host_ops_with(schedule_frame=fn(cb) { frames.push(cb) })
  let session = @UiHost.UiHostSession::new(ops, clock_us=fn() { now.val })
  let held : Array[Double] = []
  session.begin_batch()
  let row = session.create_node(HStack)
  session.set_class(row, "w-full h-[30px]")
  session.set_prop(row, TestId("row"))
  session.set_prop(row, PanEnabled(true))
  session.set_prop(row, PanThreshold(4.0))
  session.set_raw_prop(row, "pan_hold", Num(500.0))
  session.set_event_listener(
    row,
    has_events=true,
    Some(fn(ev) {
      if ev is Custom("pan_hold", [Str(raw), ..]) &&
        @UiHostCore.PanGesture::decode(raw) is Some(g) {
        held.push(g.dy)
      }
    }),
  )
  session.insert_before(session.root_id(), row)
  session.end_batch()
  let row = mock.node_by_testid("row").unwrap()
  let wait = fn(ms : Int64) {
    now.val += ms * 1000L
    let due = frames.copy()
    frames.clear()
    for f in due {
      f(0.0)
    }
  }
  mock.pointer_down(row, 5.0, 5.0, time_ms=0.0)
  wait(600L)
  assert_eq(held, [])
  mock.pointer_move(row, 5.0, 45.0, time_ms=600.0)
  wait(300L)
  // A tremble is still rest, more is not.
  mock.pointer_move(row, 5.0, 47.0, time_ms=900.0)
  wait(300L)
  assert_eq(held, [42.0])
  wait(900L)
  assert_eq(held, [42.0])
  assert_true(frames.is_empty())
  mock.pointer_move(row, 5.0, 85.0, time_ms=2100.0)
  wait(300L)
  mock.pointer_move(row, 5.0, 95.0, time_ms=2400.0)
  wait(300L)
  assert_eq(held, [42.0])
  wait(300L)
  assert_eq(held, [42.0, 90.0])
  mock.pointer_move(row, 5.0, 45.0, time_ms=2800.0)
  mock.pointer_up(row, 5.0, 45.0, time_ms=2801.0)
  wait(900L)
  assert_eq(held.length(), 2)
}
