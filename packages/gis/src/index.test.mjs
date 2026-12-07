import assert from "node:assert/strict";
import test from "node:test";
import { isValidWgs84Position, LOCATION_VERIFICATION_STATUSES } from "./index.ts";

test("accepts WGS 84 longitude/latitude bounds", () => {
  assert.equal(isValidWgs84Position([0, 0]), true);
  assert.equal(isValidWgs84Position([-180, -90]), true);
  assert.equal(isValidWgs84Position([180, 90, 25]), true);
});

test("rejects malformed or out-of-range coordinates", () => {
  assert.equal(isValidWgs84Position([]), false);
  assert.equal(isValidWgs84Position([10]), false);
  assert.equal(isValidWgs84Position([181, 0]), false);
  assert.equal(isValidWgs84Position([0, -91]), false);
  assert.equal(isValidWgs84Position([Number.NaN, 0]), false);
});

test("verification choices start with an unverified state", () => {
  assert.equal(LOCATION_VERIFICATION_STATUSES[0], "draft");
  assert.ok(LOCATION_VERIFICATION_STATUSES.includes("pending_verification"));
});
