// The Undo button in the chat app. The plugin gives each script it runs an undo step called "Claude script <time>-<number>".
// This undoes only the steps made during one job, and stops at anything that is older, newer, or the user's own.
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
const code = (from, to) => `local history = game:GetService("ChangeHistoryService")
local own = os.time()
_G.ClaudeLiteUndo = "busy"
task.delay(0.6, function() -- after this script's own step has ended
	local ok, back = pcall(function()
		local count, why = 0, ""
		for _ = 1, 80 do
			local can, name = history:GetCanUndo()
			local at = can and tonumber(tostring(name):match("^Claude script (%d+)%-"))
			if not at then why = can and "yours" or "none" break end
			if at < ${from} then why = "none" break end
			if at > ${to} and at < own then why = "newer" break end
			history:Undo()
			local _, now = history:GetCanUndo()
			if now == name then why = "stuck" break end
			if at < own then count += 1 end
		end
		return count .. "|" .. why
	end)
	_G.ClaudeLiteUndo = ok and back or ("0|error " .. tostring(back))
end)`;
const WHY = {
  yours: "You changed something after this, so I left everything alone. Use RuStudio's own undo first.",
  newer: "Something newer was changed after this. Undo the newest job first.",
  none: "There is nothing left to undo from this job.",
  stuck: "RuStudio didn't let me undo this.",
};

// run(code): runs a script in the game and gives back its answer as text
module.exports = async function undo(run, from, to) {
  const first = await run(code(from, to));
  if (first.startsWith("The loader script is not connected")) return { problem: "Open RuStudio with the plugin first." };
  if (!first.startsWith("Script ran")) return { problem: /tap Run/i.test(first) ? "Turn on \"Run without asking\" in the plugin's Tools first." : first.slice(0, 200) };
  for (let i = 0; i < 6; i++) {
    await wait(1000);
    const said = /INFO (\d+)\|(.*)/.exec(await run('error("INFO " .. tostring(_G.ClaudeLiteUndo), 0)'));
    if (!said) continue;
    const count = Number(said[1]);
    return count ? { count } : { problem: WHY[said[2]] || `It didn't work: ${said[2].slice(0, 150)}` };
  }
  return { problem: "RuStudio didn't answer. Look at your game to see if it was undone." };
};
