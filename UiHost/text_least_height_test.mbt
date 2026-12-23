///|
test "text in a column that is too short keeps its lines" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=400.0,
    viewport_h=300.0,
  )
  let session = @UiHost.UiHostSession::new(mock.host_ops())
  let add = fn(parent : Int32, class : String, kind : @UiHostCore.NativeKind) {
    let id = session.create_node(kind)
    session.set_class(id, class)
    session.insert_before(parent, id)
    id
  }
  let height = fn(id : Int32) {
    mock.frame_of(session.host_node_of(id).unwrap()).unwrap().h
  }
  let free = add(session.root_id(), "text-xs", Label)
  session.set_prop(free, Text("Chapter 1"))
  let page = add(
    session.root_id(),
    "w-[300px] h-[80px] p-3 flex flex-col",
    VStack,
  )
  let label = add(page, "text-xs", Label)
  session.set_prop(label, Text("Chapter 1"))
  let box = add(page, "w-full h-[100px]", VStack)
  session.flush()
  assert_eq(height(label), height(free))
  // The box gives way,
  assert_eq(height(label) + height(box), 56.0)
  // and so does text that says it may.
  session.set_class(label, "text-xs h-[40px] min-h-[10px] shrink-[100]")
  session.flush()
  assert_eq(height(label), 10.0)
  session.dispose()
}
