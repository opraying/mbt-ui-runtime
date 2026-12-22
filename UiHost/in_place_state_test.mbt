///|
fn in_place_session(
  frames : Array[(Int32, Double, Double)],
  exits : Array[(Int32, String, () -> Unit)],
  enters : Array[Int32],
) -> (@HostTesting.MockNativeHost, @UiHost.UiHostSession[Int32]) {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=320.0,
    viewport_h=240.0,
  )
  mock.set_motion_ops(
    Some(
      @HostDriverCore.HostMotionOps::make(
        animate_frame=fn(node, from, to, _) {
          frames.push((node, from.y, to.y))
        },
        animate_visuals=fn(_, _, _, _, _) { () },
        animate_presence_enter=fn(node, _, _) { enters.push(node) },
        animate_presence_exit=fn(node, fx, _, done) {
          exits.push((node, fx.encode(), done))
          true
        },
      ),
    ),
  )
  (mock, @UiHost.UiHostSession::new(mock.host_ops()))
}

///|
test "scroll offset: an echo is left alone, anything else scrolls" {
  let (mock, session) = in_place_session([], [], [])
  let scroll = session.create_node(Scroll)
  session.set_prop(scroll, Height(100.0))
  session.insert_before(session.root_id(), scroll)
  let seen = []
  session.set_event_listener(
    scroll,
    Some(fn(ev) { if ev is Scroll(_, y) { seen.push(y) } }),
  )
  session.flush()
  let os = session.get_node(scroll).unwrap().node
  mock.scroll_to(os, 0.0, 100.0)
  mock.scroll_to(os, 0.0, 200.0)
  assert_eq(seen, [100.0, 200.0])
  // A late answer to the first report must not pull the scroll back.
  session.set_prop(scroll, ScrollOffsetY(100.0))
  session.set_prop(scroll, ScrollOffsetY(200.0))
  assert_eq(mock.scroll_offset_of(os), (0.0, 0.0))
  // The app means this one, even when it asks for the offset it set before.
  session.set_prop(scroll, ScrollOffsetY(40.0))
  assert_eq(mock.scroll_offset_of(os), (0.0, 40.0))
  mock.scroll_to(os, 0.0, 300.0)
  session.set_prop(scroll, ScrollOffsetY(40.0))
  assert_eq(mock.scroll_offset_of(os), (0.0, 40.0))
  session.dispose()
}

///|
test "a popover that stays mounted leaves and enters like one that does not" {
  let exits = []
  let enters = []
  let (mock, session) = in_place_session([], exits, enters)
  let pop = session.create_node(Popover)
  session.set_prop(pop, Open(true))
  let panel = session.create_node(VStack)
  session.set_prop(panel, ClassName("w-20 h-10 starting:opacity-0"))
  session.insert_before(session.root_id(), pop)
  session.insert_before(pop, panel)
  session.flush()
  let pop_os = session.get_node(pop).unwrap().node
  let panel_os = session.get_node(panel).unwrap().node
  let open = fn() { mock.prop_of(pop_os, "open") }
  assert_eq(enters, [panel_os])
  session.set_prop(pop, Open(false))
  session.flush()
  assert_eq(exits.map(fn(e) { e.0 }), [panel_os])
  assert_eq(open(), Some(Open(true)))
  (exits[0].2)()
  assert_eq(open(), Some(Open(false)))
  session.set_prop(pop, Open(true))
  session.flush()
  assert_eq(enters, [panel_os, panel_os])
  // Opened again on its way out: the old exit no longer closes it.
  session.set_prop(pop, Open(false))
  session.set_prop(pop, Open(true))
  session.flush()
  (exits[1].2)()
  assert_eq(open(), Some(Open(true)))
  session.dispose()
}

///|
test "a popover whose content says nothing fades" {
  let exits = []
  let (_, session) = in_place_session([], exits, [])
  let pop = session.create_node(Popover)
  session.set_prop(pop, Open(true))
  let panel = session.create_node(VStack)
  session.insert_before(session.root_id(), pop)
  session.insert_before(pop, panel)
  session.flush()
  session.set_prop(pop, Open(false))
  assert_eq(exits.map(fn(e) { e.1 }), [
    @UiHostCore.PresenceEffect::Fade.encode(),
  ])
  session.dispose()
}

///|
test "the refresh row opens and closes with what is under it" {
  let frames = []
  let exits = []
  let enters = []
  let (mock, session) = in_place_session(frames, exits, enters)
  let list = session.create_node(Scroll)
  session.set_prop(list, Height(200.0))
  let rc = session.create_node(RefreshControl)
  let row = session.create_node(VStack)
  session.set_prop(row, Height(50.0))
  session.insert_before(session.root_id(), list)
  session.insert_before(list, rc)
  session.insert_before(list, row)
  session.flush()
  let rc_os = session.get_node(rc).unwrap().node
  let row_os = session.get_node(row).unwrap().node
  session.set_prop(rc, Checked(true))
  session.flush()
  assert_eq(frames, [(row_os, 0.0, 36.0)])
  assert_eq(enters, [rc_os])
  session.set_prop(rc, Checked(false))
  session.flush()
  assert_eq(frames, [(row_os, 0.0, 36.0), (row_os, 36.0, 0.0)])
  // The indicator goes on until it is gone.
  assert_eq(mock.prop_of(rc_os, "checked"), Some(Checked(true)))
  (exits[0].2)()
  assert_eq(mock.prop_of(rc_os, "checked"), Some(Checked(false)))
  // Other layouts do not move.
  session.set_prop(row, Height(80.0))
  session.flush()
  assert_eq(frames.length(), 2)
  session.dispose()
}
