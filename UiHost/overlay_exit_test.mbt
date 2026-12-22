///|
fn exit_session(
  retired : Array[(Int32, String, Double, () -> Unit)],
) -> (@HostTesting.MockNativeHost, @UiHost.UiHostSession[Int32]) {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=320.0,
    viewport_h=240.0,
  )
  mock.set_motion_ops(
    Some(
      @HostDriverCore.HostMotionOps::make(
        animate_frame=fn(_, _, _, _) { () },
        animate_visuals=fn(_, _, _, _, _) { () },
        presentation_frame=fn(node) { mock.frame_of(node) },
        retire_node=fn(node, fx, tr, done) {
          let ms = match tr {
            Timing(duration_ms~, ..) => duration_ms
            _ => -1.0
          }
          retired.push((node, fx.encode(), ms, done))
          true
        },
      ),
    ),
  )
  (mock, @UiHost.UiHostSession::new(mock.host_ops()))
}

///|
test "closing a popover plays its panel's starting: classes backwards" {
  let retired = []
  let (mock, session) = exit_session(retired)
  let pop = session.create_node(Popover)
  session.set_prop(pop, Open(true))
  let panel = session.create_node(VStack)
  session.set_prop(
    panel,
    ClassName(
      "w-20 h-10 starting:opacity-0 starting:scale-[0.97] transition-all duration-200",
    ),
  )
  session.insert_before(session.root_id(), pop)
  session.insert_before(pop, panel)
  session.flush()
  let pop_os = session.get_node(pop).unwrap().node
  let panel_os = session.get_node(panel).unwrap().node
  session.destroy_node(pop)
  // The panel animates; the shell stays alive around it and is told to let go.
  assert_eq(retired.length(), 1)
  let (node, fx, ms, done) = retired[0]
  assert_eq(node, panel_os)
  assert_eq(fx, @UiHostCore.PresenceEffect::Grow(scale=0.97).encode())
  assert_true((ms - 140.0).abs() < 0.001)
  assert_true(session.get_node(pop) is None)
  assert_eq(mock.kind_of(pop_os), Some(Popover))
  assert_eq(mock.children_of(pop_os), [panel_os])
  done()
  assert_eq(mock.kind_of(pop_os), None)
  assert_eq(mock.kind_of(panel_os), None)
  session.dispose()
}

///|
test "a dialog's backdrop and panel leave together" {
  let retired = []
  let (mock, session) = exit_session(retired)
  let backdrop = session.create_node(VStack)
  session.set_prop(
    backdrop,
    ClassName(
      "fixed inset-0 z-50 starting:opacity-0 transition-opacity duration-150",
    ),
  )
  let panel = session.create_node(VStack)
  session.set_prop(
    panel,
    ClassName("w-20 h-10 starting:scale-95 transition-all duration-150"),
  )
  session.insert_before(session.root_id(), backdrop)
  session.insert_before(backdrop, panel)
  session.flush()
  let backdrop_os = session.get_node(backdrop).unwrap().node
  session.destroy_node(backdrop)
  assert_eq(retired.length(), 2)
  (retired[0].3)()
  assert_eq(mock.kind_of(backdrop_os), Some(VStack))
  (retired[1].3)()
  assert_eq(mock.kind_of(backdrop_os), None)
  session.dispose()
}

///|
test "removing ordinary content does not wait for starting: classes inside it" {
  let retired = []
  let (mock, session) = exit_session(retired)
  let page = session.create_node(VStack)
  let card = session.create_node(VStack)
  session.set_prop(card, ClassName("starting:opacity-0 transition-all"))
  session.insert_before(session.root_id(), page)
  session.insert_before(page, card)
  session.flush()
  let page_os = session.get_node(page).unwrap().node
  let card_os = session.get_node(card).unwrap().node
  session.destroy_node(page)
  assert_eq(mock.kind_of(page_os), None)
  assert_eq(mock.kind_of(card_os), None)
  session.dispose()
}
