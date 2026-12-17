import Foundation
import StadiaMaps
import XCTest

final class RoutingModelTests: XCTestCase {
    private let decoder = JSONDecoder()

    func testEdgeLevelsAndSpeedLimitsDecodeAndEncodeInBothResponseModels() throws {
        let range = EdgeLevelRange(lowerBound: -1, upperBound: 2.5)
        let trace = try decoder.decode(TraceEdge.self, from: Data(#"{"levels":[[-1,2.5]],"speed_limit":"unlimited"}"#.utf8))
        XCTAssertEqual(trace.levels, [range])
        XCTAssertEqual(trace.speedLimit, .typeString("unlimited"))
        XCTAssertEqual(try decoder.decode(TraceEdge.self, from: JSONEncoder().encode(trace)), trace)

        let locateJSON = #"{"shape":"??","way_id":4853850,"levels":[0,[-1,2.5]],"speed_limit":0}"#
        let locate = try decoder.decode(LocateEdgeInfo.self, from: Data(locateJSON.utf8))
        XCTAssertEqual(locate.levels, [.typeDouble(0), .typeEdgeLevelRange(range)])
        XCTAssertEqual(locate.speedLimit, .typeInt(0))
        XCTAssertEqual(try decoder.decode(LocateEdgeInfo.self, from: JSONEncoder().encode(locate)), locate)
        XCTAssertEqual(try decoder.decode([Double].self, from: JSONEncoder().encode(range)), [-1, 2.5])
        XCTAssertThrowsError(try decoder.decode(EdgeLevelRange.self, from: Data("[0]".utf8)))
        XCTAssertThrowsError(try decoder.decode(EdgeLevelRange.self, from: Data("[0,1,2]".utf8)))
    }

    func testRoutingResponseUnionsDecodeWithoutAnID() throws {
        let route = try decoder.decode(Route200Response.self, from: Data(#"{"code":"Ok"}"#.utf8))
        XCTAssertEqual(route, .typeOsrmRouteResponse(OsrmRouteResponse(code: .ok)))

        let json = #"{"code":"Ok","tracepoints":[],"matchings":[]}"#
        let match = try decoder.decode(MapMatch200Response.self, from: Data(json.utf8))
        XCTAssertEqual(match, .typeOsrmMapMatchResponse(OsrmMapMatchResponse(code: .ok, tracepoints: [], matchings: [])))
    }

    func testMapMatchDecodesNativeAndOSRMLinearReferences() throws {
        let native = """
        {
            "trip": {
                "status": 0, "status_message": "Found route between points",
                "units": "kilometers", "language": "en-US", "legs": [], "locations": [],
                "summary": {
                    "time": 134.758, "length": 0.302, "cost": 1225.724,
                    "min_lat": 59.436744, "max_lat": 59.437304,
                    "min_lon": 24.742779, "max_lon": 24.746969,
                    "has_time_restrictions": true, "has_toll": false, "has_highway": false,
                    "has_ferry": false, "level_changes": [[0, 2.5]]
                },
                "linear_references": ["CxGYSSpEKDrvAAAF//c6Hw=="]
            }
        }
        """
        let osrm = """
        {
            "code": "Ok",
            "tracepoints": [
                {"alternatives_count": 0, "distance": 10.637, "location": [24.74278, 59.436901], "matchings_index": 0, "waypoint_index": 0},
                null
            ],
            "matchings": [{
                "confidence": 1, "distance": 302.127, "duration": 134.759,
                "geometry": "iuvjpBwvden@xEmA]oDgAwJ{Eu_@iB}SeAmUo@qWjAs@t@c@TyDDmBL{A|@uJfE}b@q@}D`Gih@_HiCuHoHuDoD{@y@yGsI",
                "legs": [],
                "linear_references": ["CxGYSSpEKDrvAAAF//c6Hw=="]
            }]
        }
        """

        guard case let .typeMapMatchRouteResponse(nativeMatch) = try decoder.decode(MapMatch200Response.self, from: Data(native.utf8)),
              case let .typeOsrmMapMatchResponse(osrmMatch) = try decoder.decode(MapMatch200Response.self, from: Data(osrm.utf8))
        else {
            XCTFail("Expected the native and OSRM map-match variants")
            return
        }
        XCTAssertEqual(nativeMatch.trip.linearReferences, ["CxGYSSpEKDrvAAAF//c6Hw=="])
        XCTAssertEqual(osrmMatch.matchings.first?.linearReferences, nativeMatch.trip.linearReferences)
        let levelChange = try XCTUnwrap(nativeMatch.trip.summary.levelChanges?.first)
        XCTAssertEqual(levelChange.count, 2)
        XCTAssertEqual(levelChange[0].value as? Int, 0)
        XCTAssertEqual(levelChange[1].value as? Double, 2.5)
        XCTAssertEqual(osrmMatch.tracepoints.first??.waypointIndex, 0)
        XCTAssertNil(osrmMatch.tracepoints.last ?? nil)
    }

    func testMatrixDecodesCellCostAndSnappedWaypoints() throws {
        let json = """
        {
            "sources_to_targets":[[{"from_index":0,"to_index":0,"time":145,"distance":0.328,"cost":873.704}]],
            "sources":[{"lat":59.436874,"lon":24.74263}],
            "targets":[{"lat":59.437303,"lon":24.746967}],
            "units":"kilometers"
        }
        """
        let matrix = try decoder.decode(MatrixResponse.self, from: Data(json.utf8))
        XCTAssertEqual(matrix.sources.first?.lat, 59.436874)
        XCTAssertEqual(matrix.targets.first?.lon, 24.746967)
        XCTAssertEqual(matrix.sourcesToTargets.first?.first?.cost, 873.704)
    }

    func testReverseIsochroneEncodesTheRequestFlag() throws {
        let request = IsochroneRequest(
            locations: [Coordinate(lat: 59.436884, lon: 24.742595)],
            costing: .auto,
            contours: [Contour(time: 1)],
            reverse: true
        )
        let data = try JSONEncoder().encode(request)
        let body = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(body["reverse"] as? Bool, true)
    }

    func testOsrmParseRegression() throws {
        let json = """
        {
            "modifier": "right",
            "instruction": "Exit the roundabout onto Rua António da Conceição Bento.",
            "type": "exit roundabout",
            "bearing_after": 15,
            "bearing_before": 316,
            "location": [
                -9.380354,
                39.358754
            ]
        }
        """
        let maneuver = try decoder.decode(OsrmStepManeuver.self, from: Data(json.utf8))
        XCTAssertEqual(maneuver.type, .exitRoundabout, "Failed to parse maneuver type")
    }
}
