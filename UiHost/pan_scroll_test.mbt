///|
test "pan_scrolls: a drag near the edge scrolls on and counts as movement" {
  let frames : Array[(Double) -> Unit] = []
  let now = Ref(0L)
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=200.0,
    viewport_h=200.0,
  )
  let ops = mock.host_ops_with(schedule_frame=fn(cb) { frames.push(cb) })
  let session = @UiHost.UiHostSession::new(ops, clock_us=fn() { now.val })
  let drags : Array[(@UiHostCore.PanPhase, Double)] = []
  let offsets : Array[Double] = []
  session.begin_batch()
  let view = session.create_node(Scroll)
  session.set_class(view, "w-full h-[200px]")
  session.set_event_listener(
    view,
    has_events=true,
    Some(fn(ev) { if ev is Scroll(_, y) { offsets.push(y) } }),
  )
  let list = session.create_node(VStack)
  session.set_class(list, "w-full flex-col")
  session.insert_before(view, list)
  for i in 0..<20 {
    let row = session.create_node(HStack)
    session.set_class(row, "w-full h-[30px] shrink-0")
    if i == 1 {
      session.set_prop(row, TestId("row"))
      session.set_prop(row, PanEnabled(true))
      session.set_prop(row, PanThreshold(4.0))
      session.set_raw_prop(row, "pan_scrolls", Bool(true))
      session.set_event_listener(
        row,
        has_events=true,
        Some(fn(ev) { if ev is Pan(p, g) { drags.push((p, g.dy)) } }),
      )
    }
    session.insert_before(list, row)
  }
  session.insert_before(session.root_id(), view)
  session.end_batch()
  let row = mock.node_by_testid("row").unwrap()
  let step = fn() {
    now.val += 16000L
    let due = frames.copy()
    frames.clear()
    for f in due {
      f(0.0)
    }
  }
  // The row begins at 30: this is 35 on the screen, then 100.
  mock.pointer_down(row, 5.0, 5.0, time_ms=0.0)
  mock.pointer_move(row, 5.0, 70.0, time_ms=10.0)
  mock.pointer_move(row, 5.0, 75.0, time_ms=20.0)
  step()
  assert_eq(offsets, [])
  assert_eq(drags, [(Start, 65.0), (Move, 70.0)])
  // To 190: ten from the lower edge.
  mock.pointer_move(row, 5.0, 160.0, time_ms=30.0)
  assert_eq(drags.last(), Some((Move, 155.0)))
  step()
  step()
  assert_eq(offsets.length(), 2)
  assert_true(offsets[1] > offsets[0] && offsets[0] > 0.0)
  // Reported again without a move of the pointer, by what was scrolled.
  assert_eq(drags.last(), Some((Move, 155.0 + offsets[1])))
  // It stops at the end of the content.
  for _ in 0..<200 {
    step()
  }
  assert_eq(offsets.last(), Some(400.0))
  assert_true(frames.is_empty())
  mock.pointer_up(row, 5.0, 160.0, time_ms=9000.0)
  assert_eq(drags.last(), Some((End, 555.0)))
}
