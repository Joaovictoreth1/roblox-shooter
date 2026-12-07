local function pointMuzzle(tool, character, target, fallback)
	local handle = tool:FindFirstChild("Handle")
	local muzzle = handle and handle:FindFirstChild("Muzzle")
	if not muzzle then
		return nil
	end

	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	local grip = hand and hand:FindFirstChild("RightGrip")
	if not grip or not grip:IsA("JointInstance") or grip.Part0 ~= hand or grip.Part1 ~= handle then
		return muzzle.WorldPosition, fallback
	end

	local handFrame = hand.CFrame
	local pivot = handFrame:PointToWorldSpace(grip.C0.Position)
	local delta = target - pivot
	local aim = if delta:Dot(fallback) > 0.05 then delta.Unit else fallback
	local up = if math.abs(aim.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	local rotation = CFrame.lookAlong(Vector3.zero, aim, up)
	local handleGrip = grip.C1
	local posedHandle = CFrame.new(pivot) * rotation
	grip.C0 = CFrame.new(grip.C0.Position) * handFrame.Rotation:Inverse() * rotation * handleGrip.Rotation
	return posedHandle:PointToWorldSpace(muzzle.Position - handleGrip.Position), aim
end

return pointMuzzle
