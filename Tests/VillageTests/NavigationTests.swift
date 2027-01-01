import Foundation
import Village

func testNavigation() {
  var view = PondNavigation()
  precondition(view.x == 0 && view.y == 0 && view.zoom == 1)
  view.magnify(by: log(2))
  view.pan(dx: 0.16, dy: -0.1)
  precondition(abs(view.x - 0.08) < 1e-9 && abs(view.y + 0.05) < 1e-9)
  view.magnify(by: -log(2))
  precondition(abs(view.zoom - 1) < 1e-9 && abs(view.x - 0.08) < 1e-9)

  view.magnify(by: 1000)
  view.pan(dx: -100, dy: 100)
  precondition(view.zoom == 5 && (-0.84 ... -0.83).contains(view.x))
  precondition(abs(view.y - 0.47) < 1e-9)
  view.magnify(by: -1000)
  precondition(view.zoom == 1 && view.x == -0.12 && view.y == 0.07)
  view.pan(dx: .nan, dy: .infinity)
  view.magnify(by: .nan)
  precondition(view.zoom == 1 && view.x == -0.12 && view.y == 0.07)
  view.reset()
  precondition(view.x == 0 && view.y == 0 && view.zoom == 1)
}
