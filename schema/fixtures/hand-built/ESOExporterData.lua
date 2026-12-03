-- Hand-built fixture for schema v1. It is NOT output from the add-on (none exists yet) and
-- holds no real character or account data. The topics fixture.long_text and fixture.dropped are
-- synthetic: they exist to exercise $parts strings and the report's dropped list. Replace this
-- file with scrubbed real output once the add-on produces some.
-- Written the way the game writes SavedVariables: one global assignment, tab indented.
ESOExporterData =
{
	["meta"] = {
		["schema"] = 1,
		["addon"] = "ESOExporter",
		["addonVersion"] = "0.1.0",
		["apiVersion"] = 101051,
		["gameVersion"] = "eso.live.12.1.7.3318083",
		["server"] = "NA Megaserver",
	},
	["account"] = {
		["topics"] = {
			["account.currency"] = {
				["kind"] = "data",
				["timestamp"] = 1795000000,
				["data"] = {
					["balances"] = {
						{
							["currency"] = 1,
							["amount"] = 12345,
						},
						{
							["currency"] = 2,
							["amount"] = 678,
						},
					},
				},
				["report"] = {
					["tables"] = 4,
					["strings"] = 0,
					["longStrings"] = 0,
					["numbers"] = 4,
					["booleans"] = 0,
					["nodes"] = 8,
					["stringBytes"] = 36,
					["dropped"] = 0,
					["droppedList"] = {
					},
					["truncated"] = false,
				},
			},
		},
	},
	["characters"] = {
		["4500000000000001"] = {
			["name"] = "Test Character One",
			["topics"] = {
				["character.identity"] = {
					["kind"] = "data",
					["timestamp"] = 1795000000,
					["data"] = {
						["raceId"] = 1,
						["classId"] = 2,
						["level"] = 50,
						["championPoints"] = 810,
						["alliance"] = 1,
						["gender"] = 2,
					},
					["report"] = {
						["tables"] = 1,
						["strings"] = 0,
						["longStrings"] = 0,
						["numbers"] = 6,
						["booleans"] = 0,
						["nodes"] = 7,
						["stringBytes"] = 46,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["truncated"] = false,
					},
				},
				["character.stats.resources"] = {
					["kind"] = "data",
					["timestamp"] = 1795000000,
					["data"] = {
						["unspentPoints"] = 0,
						["resources"] = {
							{
								["attribute"] = 1,
								["points"] = 10,
								["stats"] = {
									{
										["stat"] = 7,
										["value"] = 21500,
										["base"] = 16800,
									},
									{
										["stat"] = 8,
										["value"] = 1100,
										["base"] = 900,
									},
									{
										["stat"] = 9,
										["value"] = 1650,
										["base"] = 1350,
									},
								},
							},
							{
								["attribute"] = 2,
								["points"] = 44,
								["stats"] = {
									{
										["stat"] = 4,
										["value"] = 32100,
										["base"] = 24400,
									},
									{
										["stat"] = 5,
										["value"] = 2150,
										["base"] = 1600,
									},
									{
										["stat"] = 6,
										["value"] = 3225,
										["base"] = 2400,
									},
								},
							},
							{
								["attribute"] = 3,
								["points"] = 10,
								["stats"] = {
									{
										["stat"] = 29,
										["value"] = 15200,
										["base"] = 12900,
									},
									{
										["stat"] = 30,
										["value"] = 980,
										["base"] = 780,
									},
									{
										["stat"] = 31,
										["value"] = 1470,
										["base"] = 1170,
									},
								},
							},
						},
						["otherStats"] = {
							{
								["stat"] = 48,
								["value"] = 120,
								["base"] = 120,
							},
							{
								["stat"] = 49,
								["value"] = 9,
								["base"] = 9,
							},
							{
								["stat"] = 50,
								["value"] = 7,
								["base"] = 7,
							},
						},
					},
					["report"] = {
						["tables"] = 21,
						["strings"] = 0,
						["longStrings"] = 0,
						["numbers"] = 43,
						["booleans"] = 0,
						["nodes"] = 64,
						["stringBytes"] = 248,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["truncated"] = false,
					},
				},
				["character.stats.offense"] = {
					["kind"] = "data",
					["timestamp"] = 1795000000,
					["data"] = {
						["stats"] = {
							{
								["stat"] = 25,
								["value"] = 1200,
								["base"] = 900,
							},
							{
								["stat"] = 35,
								["value"] = 4300,
								["base"] = 2900,
							},
							{
								["stat"] = 44,
								["value"] = 6400,
								["base"] = 2200,
							},
						},
					},
					["report"] = {
						["tables"] = 5,
						["strings"] = 0,
						["longStrings"] = 0,
						["numbers"] = 9,
						["booleans"] = 0,
						["nodes"] = 14,
						["stringBytes"] = 44,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["truncated"] = false,
					},
				},
				["character.stats.advanced"] = {
					["kind"] = "data",
					["timestamp"] = 1795000000,
					["data"] = {
						["stats"] = {
							{
								["category"] = 1,
								["type"] = 10,
								["format"] = 2,
								["flat"] = 1750,
								["percent"] = 52.5,
							},
							{
								["type"] = 3,
								["format"] = 0,
							},
						},
					},
					["report"] = {
						["tables"] = 4,
						["strings"] = 0,
						["longStrings"] = 0,
						["numbers"] = 7,
						["booleans"] = 0,
						["nodes"] = 11,
						["stringBytes"] = 44,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["truncated"] = false,
					},
				},
				["character.stats.defense"] = {
					["kind"] = "data",
					["timestamp"] = 1795000000,
					["data"] = {
						["stats"] = {
							{
								["stat"] = 22,
								["value"] = 18600,
								["base"] = 13300,
							},
							{
								["stat"] = 33,
								["value"] = 18600,
								["base"] = 13300,
							},
							{
								["stat"] = 2,
								["value"] = 1320,
								["base"] = 0,
							},
						},
					},
					["report"] = {
						["tables"] = 5,
						["strings"] = 0,
						["longStrings"] = 0,
						["numbers"] = 9,
						["booleans"] = 0,
						["nodes"] = 14,
						["stringBytes"] = 44,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["truncated"] = false,
					},
				},
			},
		},
		["4500000000000002"] = {
			["name"] = "Test Character Two",
			["topics"] = {
				["character.identity"] = {
					["kind"] = "data",
					["timestamp"] = 1795000060,
					["data"] = {
						["raceId"] = 5,
						["classId"] = 1,
						["level"] = 12,
						["championPoints"] = 0,
						["alliance"] = 3,
						["gender"] = 1,
					},
					["report"] = {
						["tables"] = 1,
						["strings"] = 0,
						["longStrings"] = 0,
						["numbers"] = 6,
						["booleans"] = 0,
						["nodes"] = 7,
						["stringBytes"] = 46,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["truncated"] = false,
					},
				},
				["fixture.long_text"] = {
					["kind"] = "data",
					["timestamp"] = 1795000060,
					["data"] = {
						["text"] = {
							["$parts"] = {
								"First line of a synthetic long string.\n",
								"Second line, kept whole when it fits.\n",
								"Third line ends the text.\n",
							},
						},
					},
					["report"] = {
						["tables"] = 1,
						["strings"] = 0,
						["longStrings"] = 1,
						["numbers"] = 0,
						["booleans"] = 0,
						["nodes"] = 2,
						["stringBytes"] = 107,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["truncated"] = false,
					},
				},
				["fixture.dropped"] = {
					["kind"] = "data",
					["timestamp"] = 1795000060,
					["data"] = {
						["count"] = 3,
						["enabled"] = true,
					},
					["report"] = {
						["tables"] = 1,
						["strings"] = 0,
						["longStrings"] = 0,
						["numbers"] = 1,
						["booleans"] = 1,
						["nodes"] = 3,
						["stringBytes"] = 20,
						["dropped"] = 1,
						["droppedList"] = {
							"callback (function)",
						},
						["truncated"] = false,
					},
				},
			},
		},
	},
}
