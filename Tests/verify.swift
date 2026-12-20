import Foundation

@main struct Verify {
    static func main() throws {
        let target = ["bundle": ["_0": indicator]]
        let other = ["bundle": ["_0": "example.other"]]
        let data = try encode([other, ["isAllowed": true], target, ["isAllowed": true, "keep": "value"]])
        let hidden = try decode(updated(data, allowed: false))
        precondition((hidden[0] as? NSDictionary) == other as NSDictionary)
        precondition((hidden[1] as? NSDictionary) == ["isAllowed": true] as NSDictionary)
        precondition((hidden[3] as? NSDictionary) == ["isAllowed": false, "keep": "value"] as NSDictionary)
        let enabled = try decode(updated(encode(hidden), allowed: true))
        precondition((enabled[3] as? NSDictionary) == ["isAllowed": true, "keep": "value"] as NSDictionary)
        let unrelated = try encode([other, ["isAllowed": true]])
        let duplicate = try encode([target, ["isAllowed": false], target, ["isAllowed": true]])
        let added = try decode(updated(unrelated, allowed: false))
        precondition(added.count == 4)
        precondition((added[0] as? NSDictionary) == other as NSDictionary)
        precondition((added[1] as? NSDictionary) == ["isAllowed": true] as NSDictionary)
        precondition((added[2] as? NSDictionary) == target as NSDictionary)
        precondition((added[3] as? [String: Any])?["isAllowed"] as? Bool == false)
        for invalid in [duplicate, Data(), try encode([target, ["isAllowed": "unknown"]])] {
            precondition((try? updated(invalid, allowed: false)) == nil)
        }
        print("PASS: only the target visibility changes; unknown input fails closed.")
    }
}
