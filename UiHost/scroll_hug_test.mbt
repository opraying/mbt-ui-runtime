///|
/// A page of 400 by 300, and what makes a box in it with a class.
fn scroll_page() -> (
  @UiHost.UiHostSession[Int32],
  (Int32, String, @UiHostCore.NativeKind) -> Int32,
  (Int32) -> (Double, Double),
) {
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
  let size = fn(id : Int32) {
    let r = mock.frame_of(session.host_node_of(id).unwrap()).unwrap()
    (r.w, r.h)
  }
  (session, add, size)
}

///|
test "scroll: with max-h it is as high as what is in it, and no higher than that" {
  let (session, add, size) = scroll_page()
  let page = add(session.root_id(), "w-full h-full flex-col", VStack)
  let list = add(page, "w-full max-h-[100px]", Scroll)
  let first = add(list, "w-full h-[30px] shrink-0", VStack)
  session.flush()
  assert_eq(size(list), (400.0, 30.0))
  // It follows its content,
  session.set_class(first, "w-full h-[50px] shrink-0")
  session.flush()
  assert_eq(size(list), (400.0, 50.0))
  // up to the limit,
  let second = add(list, "w-full h-[90px] shrink-0", VStack)
  session.flush()
  assert_eq(size(list), (400.0, 100.0))
  // and back.
  session.detach_node(second)
  session.flush()
  assert_eq(size(list), (400.0, 50.0))
  session.dispose()
}

///|
test "scroll: gives way next to something else, however much it holds" {
  let (session, add, size) = scroll_page()
  let page = add(session.root_id(), "w-full h-full flex-col", VStack)
  let head = add(page, "w-full h-[40px] shrink-0", VStack)
  let list = add(page, "w-full flex-1", Scroll)
  ignore(add(list, "w-full h-[900px] shrink-0", VStack))
  session.flush()
  assert_eq(size(head), (400.0, 40.0))
  assert_eq(size(list), (400.0, 260.0))
  session.dispose()
}

///|
test "scroll: a strip that scrolls sideways is as high as what is in it" {
  let (session, add, size) = scroll_page()
  let page = add(session.root_id(), "w-full flex-col items-stretch", VStack)
  let strip = session.create_node(Scroll)
  session.set_class(strip, "w-full")
  session.set_prop(strip, Horizontal(true))
  session.insert_before(page, strip)
  let low = add(strip, "w-[300px] h-[40px] shrink-0", VStack)
  let high = add(strip, "w-[300px] h-[70px] shrink-0", VStack)
  session.flush()
  assert_eq(size(strip), (400.0, 70.0))
  assert_eq(size(page), (400.0, 70.0))
  session.set_class(high, "w-[300px] h-[20px] shrink-0")
  session.flush()
  assert_eq(size(strip), (400.0, 40.0))
  assert_eq(size(low), (300.0, 40.0))
  session.dispose()
}

///|
test "scroll: one in the other settles in the same flush" {
  let (session, add, size) = scroll_page()
  let page = add(session.root_id(), "w-full h-full flex-col", VStack)
  let outer = add(page, "w-full max-h-[200px]", Scroll)
  let strip = session.create_node(Scroll)
  session.set_class(strip, "w-full shrink-0")
  session.set_prop(strip, Horizontal(true))
  session.insert_before(outer, strip)
  ignore(add(strip, "w-[900px] h-[60px] shrink-0", VStack))
  session.flush()
  assert_eq(size(strip), (400.0, 60.0))
  assert_eq(size(outer), (400.0, 60.0))
  session.dispose()
}
