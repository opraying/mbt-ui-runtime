///|
test "animate_layout: a new value moves the whole layout, a first one does not" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=400.0,
    viewport_h=400.0,
  )
  let moved : Array[(Int32, Double, Double, Double)] = []
  mock.set_motion_ops(
    Some(
      @HostDriverCore.HostMotionOps::make(
        animate_frame=fn(node, from, to, tr) {
          let ms = match tr {
            Timing(duration_ms~, ..) => duration_ms
            _ => -1.0
          }
          moved.push((node, to.y - from.y, to.h - from.h, ms))
        },
        animate_visuals=fn(_, _, _, _, _) { () },
        presentation_frame=fn(node) { mock.frame_of(node) },
      ),
    ),
  )
  let session = @UiHost.UiHostSession::new(mock.host_ops())
  let node = fn(class : String, parent : Int32) {
    let id = session.create_node(VStack)
    session.set_prop(id, ClassName(class))
    session.insert_before(parent, id)
    id
  }
  let col = node("w-40 flex-col", session.root_id())
  let fold = node("w-full flex-col overflow-hidden", col)
  ignore(node("w-full h-8", fold))
  let below = node("w-full h-8", col)
  let set_state = fn(v : String) {
    session.set_prop(fold, CustomProp("animate_layout", Str(v)))
  }
  set_state("closed")
  session.flush()
  assert_true(moved.is_empty())
  // Opened: the fold grows and what is below it goes along.
  set_state("open")
  let body = node("w-full h-20", fold)
  session.flush()
  let os = fn(id : Int32) { session.host_node_of(id).unwrap() }
  assert_true(moved.contains((os(fold), 0.0, 80.0, 200.0)))
  assert_true(moved.contains((os(below), 80.0, 0.0, 200.0)))
  // Another change without a new value goes there at once.
  moved.clear()
  session.set_prop(body, ClassName("w-full h-10"))
  session.flush()
  assert_true(moved.is_empty())
  // The pace can be set.
  session.set_prop(fold, CustomProp("animate_layout_ms", Num(300.0)))
  session.flush()
  moved.clear()
  set_state("closed")
  session.destroy_node(body)
  session.flush()
  assert_true(moved.contains((os(below), -40.0, 0.0, 300.0)))
  session.dispose()
}
