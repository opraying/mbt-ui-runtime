///|
fn role(session : @UiHost.UiHostSession[Int32], id : Int32) -> Unit {
  session.set_prop(
    id,
    @UiHostCore.decode_host_prop("role", Str("dialog")).unwrap(),
  )
}

///|
fn open_dialog(
  session : @UiHost.UiHostSession[Int32],
  layer : String,
  with_field~ : Bool,
) -> (Int32, Int32) {
  let backdrop = session.create_node(VStack)
  session.set_class(backdrop, layer)
  let panel = session.create_node(VStack)
  role(session, panel)
  let inner = session.create_node(
    if with_field {
      TextField
    } else {
      RowButton
    },
  )
  session.insert_before(session.root_id(), backdrop)
  session.insert_before(backdrop, panel)
  session.insert_before(panel, inner)
  session.flush()
  (backdrop, inner)
}

///|
fn focus_session() -> (@UiHost.UiHostSession[Int32], Int32) {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=320.0,
    viewport_h=240.0,
  )
  let session = @UiHost.UiHostSession::new(mock.host_ops())
  let page = session.create_node(TextField)
  session.insert_before(session.root_id(), page)
  session.flush()
  ignore(
    session.run_host_effect_on_live("native_focus", session.get_node(page), ""),
  )
  (session, page)
}

///|
test "a dialog focuses its first text input and gives the focus back" {
  let (session, page) = focus_session()
  let (first, field) = open_dialog(session, "fixed inset-0", with_field=true)
  assert_eq(session.focused_node_id(), Some(field))
  // One on top of it, then both close at once.
  let (second, inner) = open_dialog(session, "fixed inset-0", with_field=true)
  assert_eq(session.focused_node_id(), Some(inner))
  session.destroy_node(second)
  session.flush()
  assert_eq(session.focused_node_id(), Some(field))
  let (third, _) = open_dialog(session, "fixed inset-0", with_field=true)
  session.destroy_node(third)
  session.destroy_node(first)
  session.flush()
  assert_eq(session.focused_node_id(), Some(page))
  session.dispose()
}

///|
test "a dialog without a text input still takes the keyboard from the page" {
  let (session, page) = focus_session()
  let (dialog, _) = open_dialog(session, "fixed inset-0", with_field=false)
  assert_eq(session.focused_node_id(), None)
  session.destroy_node(dialog)
  session.flush()
  assert_eq(session.focused_node_id(), Some(page))
  session.dispose()
}

///|
test "a panel laid out in the page leaves the focus alone" {
  let (session, page) = focus_session()
  ignore(open_dialog(session, "w-20 h-10", with_field=true))
  assert_eq(session.focused_node_id(), Some(page))
  session.dispose()
}
