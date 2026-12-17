import Foundation
import StadiaMaps
import XCTest

final class ElevationModelTests: XCTestCase {
    func testUnknownHeightKeepsItsPosition() throws {
        let json = """
        {
            "shape": [{"lat": 59.436884, "lon": 24.742595}, {"lat": 59.4372, "lon": 24.7473}],
            "height": [45, null]
        }
        """
        let response = try JSONDecoder().decode(HeightResponse.self, from: Data(json.utf8))
        XCTAssertEqual(response.height, [45, nil])
        XCTAssertEqual(response.shape?.count, response.height?.count)
    }
}
