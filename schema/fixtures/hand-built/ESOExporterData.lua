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
			["account.inventory.house_storage"] = {
				["data"] = {
					["bags"] = {
						[1] = {
							["bag"] = 7,
							["items"] = {
								[1] = {
									["count"] = 1,
									["link"] = "|H1:item:45000:1:1:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0|h|h",
									["slot"] = 0,
								},
							},
							["size"] = 30,
							["used"] = 1,
						},
					},
				},
				["kind"] = "data",
				["report"] = {
					["booleans"] = 0,
					["dropped"] = 0,
					["droppedList"] = {
					},
					["longStrings"] = 0,
					["nodes"] = 11,
					["numbers"] = 5,
					["stringBytes"] = 91,
					["strings"] = 1,
					["tables"] = 5,
					["truncated"] = false,
				},
				["timestamp"] = 1795000000,
			},
			["account.inventory.furnishing_vault"] = {
				["data"] = {
					["bags"] = {
						[1] = {
							["bag"] = 18,
							["items"] = {
								[1] = {
									["count"] = 1,
									["link"] = "|H1:item:45100:1:1:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0|h|h",
									["slot"] = 0,
								},
							},
							["size"] = 500,
							["used"] = 1,
						},
					},
				},
				["kind"] = "data",
				["report"] = {
					["booleans"] = 0,
					["dropped"] = 0,
					["droppedList"] = {
					},
					["longStrings"] = 0,
					["nodes"] = 11,
					["numbers"] = 5,
					["stringBytes"] = 91,
					["strings"] = 1,
					["tables"] = 5,
					["truncated"] = false,
				},
				["timestamp"] = 1795000000,
			},
			["account.companions"] = {
				["data"] = {
					["companions"] = {
						[1] = {
							["collectibleId"] = 71,
							["unlocked"] = true,
						},
						[2] = {
							["collectibleId"] = 72,
							["unlocked"] = false,
						},
					},
				},
				["kind"] = "data",
				["report"] = {
					["booleans"] = 2,
					["dropped"] = 0,
					["droppedList"] = {
					},
					["longStrings"] = 0,
					["nodes"] = 8,
					["numbers"] = 2,
					["stringBytes"] = 52,
					["strings"] = 0,
					["tables"] = 4,
					["truncated"] = false,
				},
				["timestamp"] = 1795000000,
			},
			["account.housing"] = {
				["data"] = {
					["houses"] = {
						[1] = {
							["collectibleId"] = 61,
							["houseId"] = 4,
							["nickname"] = "Test Character Two",
							["unlocked"] = true,
						},
						[2] = {
							["collectibleId"] = 62,
							["houseId"] = 5,
							["unlocked"] = false,
						},
					},
					["primaryHouseId"] = 4,
				},
				["kind"] = "data",
				["report"] = {
					["booleans"] = 2,
					["dropped"] = 0,
					["droppedList"] = {
					},
					["longStrings"] = 0,
					["nodes"] = 12,
					["numbers"] = 5,
					["stringBytes"] = 102,
					["strings"] = 1,
					["tables"] = 4,
					["truncated"] = false,
				},
				["timestamp"] = 1795000000,
			},
			["account.guilds"] = {
				["data"] = {
					["guilds"] = {
						[1] = {
							["alliance"] = 1,
							["id"] = 555,
							["memberCount"] = 120,
							["name"] = "Test Guild One",
							["rankId"] = 2,
							["rankIndex"] = 3,
						},
					},
				},
				["kind"] = "data",
				["report"] = {
					["booleans"] = 0,
					["dropped"] = 0,
					["droppedList"] = {
					},
					["longStrings"] = 0,
					["nodes"] = 9,
					["numbers"] = 5,
					["stringBytes"] = 60,
					["strings"] = 1,
					["tables"] = 3,
					["truncated"] = false,
				},
				["timestamp"] = 1795000000,
			},
			["account.collectibles"] = {
				["data"] = {
					["collectibles"] = {
						[1] = {
							["categoryType"] = 2,
							["id"] = 21,
							["nickname"] = "Test Character Two",
							["unlocked"] = true,
						},
						[2] = {
							["categoryType"] = 2,
							["id"] = 22,
							["unlocked"] = false,
						},
					},
				},
				["kind"] = "data",
				["report"] = {
					["booleans"] = 2,
					["dropped"] = 0,
					["droppedList"] = {
					},
					["longStrings"] = 0,
					["nodes"] = 11,
					["numbers"] = 4,
					["stringBytes"] = 82,
					["strings"] = 1,
					["tables"] = 4,
					["truncated"] = false,
				},
				["timestamp"] = 1795000000,
			},
			["account.achievements"] = {
				["data"] = {
					["achievements"] = {
						[1] = {
							["completed"] = true,
							["id"] = 11,
							["timestamp"] = 1790000000,
						},
						[2] = {
							["completed"] = false,
							["criteria"] = {
								[1] = {
									[1] = 3,
									[2] = 10,
								},
							},
							["id"] = 12,
						},
					},
					["earnedPoints"] = 10,
				},
				["kind"] = "data",
				["report"] = {
					["booleans"] = 2,
					["dropped"] = 0,
					["droppedList"] = {
					},
					["longStrings"] = 0,
					["nodes"] = 14,
					["numbers"] = 6,
					["stringBytes"] = 63,
					["strings"] = 0,
					["tables"] = 6,
					["truncated"] = false,
				},
				["timestamp"] = 1795000000,
			},
			["account.inventory.craft_bag"] = {
				["data"] = {
					["hasAccess"] = true,
					["items"] = {
					},
				},
				["kind"] = "data",
				["report"] = {
					["booleans"] = 1,
					["dropped"] = 0,
					["droppedList"] = {
					},
					["longStrings"] = 0,
					["nodes"] = 3,
					["numbers"] = 0,
					["stringBytes"] = 14,
					["strings"] = 0,
					["tables"] = 2,
					["truncated"] = false,
				},
				["timestamp"] = 1795000000,
			},
			["account.inventory.bank"] = {
				["data"] = {
					["bags"] = {
						[1] = {
							["bag"] = 2,
							["items"] = {
								[1] = {
									["count"] = 200,
									["link"] = "|H1:item:45000:1:1:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0|h|h",
									["slot"] = 1,
								},
							},
							["size"] = 480,
							["used"] = 1,
						},
					},
				},
				["kind"] = "data",
				["report"] = {
					["booleans"] = 0,
					["dropped"] = 0,
					["droppedList"] = {
					},
					["longStrings"] = 0,
					["nodes"] = 11,
					["numbers"] = 5,
					["stringBytes"] = 91,
					["strings"] = 1,
					["tables"] = 5,
					["truncated"] = false,
				},
				["timestamp"] = 1795000000,
			},
			["account.currency"] = {
				["data"] = {
					["currencies"] = {
						[1] = {
							["amount"] = 12345,
							["location"] = 1,
							["type"] = 1,
						},
						[2] = {
							["amount"] = 0,
							["location"] = 3,
							["type"] = 8,
						},
					},
				},
				["kind"] = "data",
				["report"] = {
					["booleans"] = 0,
					["dropped"] = 0,
					["droppedList"] = {
					},
					["longStrings"] = 0,
					["nodes"] = 10,
					["numbers"] = 6,
					["stringBytes"] = 46,
					["strings"] = 0,
					["tables"] = 4,
					["truncated"] = false,
				},
				["timestamp"] = 1795000000,
			},
		},
	},
	["characters"] = {
		["4500000000000001"] = {
			["name"] = "Test Character One",
			["topics"] = {
				["character.companion"] = {
					["data"] = {
						["bar"] = {
							[1] = {
								["id"] = 9001,
								["index"] = 3,
							},
						},
						["collectibleId"] = 71,
						["companionId"] = 1,
						["experience"] = 300,
						["gear"] = {
							[1] = {
								["count"] = 1,
								["link"] = "|H1:item:45000:1:1:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0|h|h",
								["slot"] = 0,
							},
						},
						["level"] = 12,
						["rapport"] = -5,
						["rapportLevel"] = 2,
						["skillLines"] = {
						},
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 0,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 17,
						["numbers"] = 10,
						["stringBytes"] = 153,
						["strings"] = 1,
						["tables"] = 6,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.pvp"] = {
					["data"] = {
						["campaignId"] = 95,
						["rank"] = 10,
						["rankPoints"] = 5000,
						["rewardTier"] = 1,
						["subRank"] = 1,
						["tierProgress"] = 10,
						["tierTotal"] = 100,
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 0,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 8,
						["numbers"] = 7,
						["stringBytes"] = 62,
						["strings"] = 0,
						["tables"] = 1,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.quests.completed"] = {
					["data"] = {
						["quests"] = {
							[1] = {
								["id"] = 800,
								["type"] = 1,
							},
							[2] = {
								["id"] = 801,
								["type"] = 2,
							},
						},
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 0,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 8,
						["numbers"] = 4,
						["stringBytes"] = 18,
						["strings"] = 0,
						["tables"] = 4,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.quests.journal"] = {
					["data"] = {
						["quests"] = {
							[1] = {
								["completed"] = false,
								["id"] = 900,
								["index"] = 1,
								["level"] = 50,
								["repeatType"] = 0,
								["stepType"] = 1,
								["tracked"] = true,
								["type"] = 0,
							},
						},
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 2,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 11,
						["numbers"] = 6,
						["stringBytes"] = 56,
						["strings"] = 0,
						["tables"] = 3,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.progression"] = {
					["data"] = {
						["championXP"] = 2000,
						["enlightenedAvailable"] = true,
						["enlightenedPool"] = 0,
						["xp"] = 100,
						["xpMax"] = 1000,
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 1,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 6,
						["numbers"] = 4,
						["stringBytes"] = 52,
						["strings"] = 0,
						["tables"] = 1,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.crafting.motifs"] = {
					["data"] = {
						["collections"] = {
							[1] = {
								["books"] = {
									[1] = {
										["bookId"] = 700,
										["known"] = true,
									},
									[2] = {
										["bookId"] = 701,
										["known"] = false,
									},
								},
								["categoryId"] = 7,
								["collectionId"] = 70,
							},
						},
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 2,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 12,
						["numbers"] = 4,
						["stringBytes"] = 60,
						["strings"] = 0,
						["tables"] = 6,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.crafting.research"] = {
					["data"] = {
						["crafts"] = {
							[1] = {
								["craftingType"] = 1,
								["lines"] = {
									[1] = {
										["index"] = 1,
										["traits"] = {
											[1] = {
												["known"] = true,
												["trait"] = 1,
											},
											[2] = {
												["duration"] = 600,
												["known"] = false,
												["remaining"] = 300,
												["trait"] = 2,
											},
										},
									},
								},
								["maxResearch"] = 3,
							},
						},
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 2,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 17,
						["numbers"] = 7,
						["stringBytes"] = 82,
						["strings"] = 0,
						["tables"] = 8,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.crafting.recipes"] = {
					["data"] = {
						["recipes"] = {
							[1] = {
								["index"] = 1,
								["itemId"] = 101,
								["known"] = true,
								["list"] = 1,
							},
							[2] = {
								["index"] = 2,
								["itemId"] = 102,
								["known"] = false,
								["list"] = 1,
							},
						},
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 2,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 12,
						["numbers"] = 6,
						["stringBytes"] = 47,
						["strings"] = 0,
						["tables"] = 4,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.antiquities"] = {
					["data"] = {
						["antiquities"] = {
							[1] = {
								["id"] = 31,
								["loreAcquired"] = 1,
								["loreEntries"] = 3,
								["recovered"] = 1,
							},
							[2] = {
								["hasLead"] = true,
								["id"] = 32,
								["leadSeconds"] = 3600,
								["loreAcquired"] = 0,
								["loreEntries"] = 0,
								["recovered"] = 0,
							},
						},
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 1,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 14,
						["numbers"] = 9,
						["stringBytes"] = 97,
						["strings"] = 0,
						["tables"] = 4,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.titles"] = {
					["data"] = {
						["current"] = 1,
						["titles"] = {
							[1] = "Test Title",
							[2] = "Other Title",
						},
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 0,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 5,
						["numbers"] = 1,
						["stringBytes"] = 34,
						["strings"] = 2,
						["tables"] = 2,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.inventory.backpack"] = {
					["data"] = {
						["items"] = {
							[1] = {
								["count"] = 5,
								["junk"] = true,
								["link"] = "|H1:item:45000:1:1:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0|h|h",
								["slot"] = 0,
							},
							[2] = {
								["condition"] = 90,
								["count"] = 1,
								["link"] = "|H1:item:45000:1:1:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0|h|h",
								["locked"] = true,
								["setId"] = 40,
								["slot"] = 3,
								["trait"] = 7,
							},
						},
						["size"] = 60,
						["used"] = 2,
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 2,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 17,
						["numbers"] = 9,
						["stringBytes"] = 184,
						["strings"] = 2,
						["tables"] = 4,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.currency"] = {
					["data"] = {
						["currencies"] = {
							[1] = {
								["amount"] = 678,
								["location"] = 0,
								["type"] = 1,
							},
						},
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 0,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 6,
						["numbers"] = 3,
						["stringBytes"] = 28,
						["strings"] = 0,
						["tables"] = 3,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.identity"] = {
					["kind"] = "data",
					["timestamp"] = 1795000000,
					["data"] = {
						["raceId"] = 1,
						["classId"] = 2,
						["level"] = 50,
						["championPoints"] = 810,
						["lfgRole"] = 3,
						["curseType"] = 0,
						["alliance"] = 1,
						["gender"] = 2,
					},
					["report"] = {
						["tables"] = 1,
						["strings"] = 0,
						["longStrings"] = 0,
						["numbers"] = 8,
						["booleans"] = 0,
						["nodes"] = 9,
						["stringBytes"] = 62,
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
				["character.equipment.worn"] = {
					["data"] = {
						["items"] = {
							{
								["appliedEnchantId"] = 0,
								["armorType"] = 3,
								["condition"] = 96,
								["count"] = 1,
								["displayQuality"] = 5,
								["finalEnchantId"] = 200,
								["link"] = "|H0:item:100001:364:50:0:0:0|h|h",
								["requiredChampionPoints"] = 160,
								["requiredLevel"] = 50,
								["setId"] = 500,
								["slot"] = 0,
								["trait"] = 18,
								["weaponType"] = 0,
							},
							{
								["appliedEnchantId"] = 210,
								["armorType"] = 0,
								["charges"] = 320,
								["count"] = 1,
								["finalEnchantId"] = 210,
								["link"] = "|H0:item:100002:364:50:0:0:0|h|h",
								["maxCharges"] = 500,
								["slot"] = 4,
								["trait"] = 7,
								["weaponType"] = 12,
							},
						},
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 0,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 27,
						["numbers"] = 21,
						["stringBytes"] = 283,
						["strings"] = 2,
						["tables"] = 4,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.champion_points.assigned"] = {
					["data"] = {
						["disciplines"] = {
							{
								["id"] = 1,
								["index"] = 1,
								["spentPoints"] = 300,
								["stars"] = {
									{
										["abilityId"] = 900001,
										["id"] = 11,
										["index"] = 1,
										["maxPoints"] = 100,
										["points"] = 50,
										["type"] = 2,
									},
									{
										["abilityId"] = 900002,
										["id"] = 12,
										["index"] = 2,
										["maxPoints"] = 100,
										["points"] = 0,
										["type"] = 0,
									},
								},
								["type"] = 1,
								["unspentPoints"] = 5,
							},
							{
								["id"] = 2,
								["index"] = 2,
								["spentPoints"] = 0,
								["stars"] = {
									{
										["abilityId"] = 900003,
										["id"] = 21,
										["index"] = 1,
										["maxPoints"] = 1,
										["points"] = 0,
										["type"] = 1,
									},
								},
								["type"] = 2,
								["unspentPoints"] = 0,
							},
						},
						["pointsEarned"] = 1200,
						["unlocked"] = true,
						["xp"] = 4500,
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 1,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 40,
						["numbers"] = 30,
						["stringBytes"] = 218,
						["strings"] = 0,
						["tables"] = 9,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.champion_points.slotted"] = {
					["data"] = {
						["slots"] = {
							{
								["disciplineId"] = 1,
								["id"] = 11,
								["index"] = 1,
							},
							{
								["id"] = 21,
								["index"] = 5,
							},
						},
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 0,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 9,
						["numbers"] = 5,
						["stringBytes"] = 31,
						["strings"] = 0,
						["tables"] = 4,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.wheels.ally"] = {
					["data"] = {
						["slots"] = {
							{
								["categoryType"] = 12,
								["id"] = 7000,
								["index"] = 2,
								["type"] = 4,
							},
							{
								["categoryType"] = 12,
								["id"] = 7001,
								["index"] = 5,
								["type"] = 4,
							},
						},
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 0,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 12,
						["numbers"] = 8,
						["stringBytes"] = 51,
						["strings"] = 0,
						["tables"] = 4,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.wheels.memento"] = {
					["data"] = {
						["slots"] = {
							{
								["categoryType"] = 3,
								["id"] = 100,
								["index"] = 3,
								["type"] = 4,
							},
						},
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 0,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 7,
						["numbers"] = 4,
						["stringBytes"] = 28,
						["strings"] = 0,
						["tables"] = 3,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.wheels.emote"] = {
					["data"] = {
						["slots"] = {
							{
								["id"] = 42,
								["index"] = 1,
								["type"] = 5,
							},
						},
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 0,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 6,
						["numbers"] = 3,
						["stringBytes"] = 16,
						["strings"] = 0,
						["tables"] = 3,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.wheels.tool"] = {
					["data"] = {
						["slots"] = {
						},
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 0,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 2,
						["numbers"] = 0,
						["stringBytes"] = 5,
						["strings"] = 0,
						["tables"] = 2,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.effects"] = {
					["data"] = {
						["savedAt"] = 91234.5,
						["effects"] = {
							{
								["index"] = 1,
								["abilityId"] = 13940,
								["slot"] = 1,
								["stacks"] = 0,
								["timeStarted"] = 91000.5,
								["timeEnding"] = 0,
								["effectType"] = 1,
								["abilityType"] = 1,
								["statusEffectType"] = 0,
								["canClickOff"] = false,
								["castByPlayer"] = false,
								["mundus"] = true,
							},
						},
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 3,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 16,
						["numbers"] = 10,
						["stringBytes"] = 125,
						["strings"] = 0,
						["tables"] = 3,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.skills.bars"] = {
					["data"] = {
						["activeCategory"] = 0,
						["bars"] = {
							{
								["category"] = 0,
								["slots"] = {
									{
										["abilityId"] = 700003,
										["craftedAbilityId"] = 5,
										["id"] = 5,
										["index"] = 3,
										["scriptIds"] = {
											11,
											12,
											13,
										},
										["type"] = 9,
									},
									{
										["abilityId"] = 700001,
										["id"] = 700001,
										["index"] = 8,
										["type"] = 1,
									},
								},
							},
						},
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 0,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 21,
						["numbers"] = 14,
						["stringBytes"] = 96,
						["strings"] = 0,
						["tables"] = 7,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.skills.lines"] = {
					["data"] = {
						["availableSkillPoints"] = 3,
						["lines"] = {
							{
								["abilities"] = {
									{
										["abilityId"] = 700001,
										["baseAbilityId"] = 700000,
										["earnedRank"] = 1,
										["index"] = 1,
										["morph"] = 1,
										["passive"] = false,
										["progressionId"] = 70,
										["progressionIndex"] = 7,
										["purchased"] = true,
										["rank"] = 4,
										["ultimate"] = true,
									},
									{
										["abilityId"] = 700002,
										["earnedRank"] = 8,
										["index"] = 2,
										["maxUpgradeLevel"] = 2,
										["passive"] = true,
										["purchased"] = false,
										["ultimate"] = false,
										["upgradeLevel"] = 1,
									},
									{
										["abilityId"] = 700003,
										["craftedAbilityId"] = 5,
										["earnedRank"] = 1,
										["index"] = 3,
										["passive"] = false,
										["purchased"] = true,
										["scriptIds"] = {
											11,
											12,
											13,
										},
										["ultimate"] = false,
									},
								},
								["classId"] = 6,
								["id"] = 600,
								["index"] = 1,
								["isActive"] = true,
								["isDiscovered"] = true,
								["rank"] = 50,
								["type"] = 1,
							},
						},
						["skyShards"] = 12,
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 11,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 46,
						["numbers"] = 27,
						["stringBytes"] = 332,
						["strings"] = 0,
						["tables"] = 8,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
				},
				["character.equipment.quickslots"] = {
					["data"] = {
						["current"] = 4,
						["slots"] = {
							{
								["count"] = 87,
								["id"] = 100003,
								["index"] = 4,
								["link"] = "|H0:item:100003:364:50:0:0:0|h|h",
								["type"] = 2,
							},
							{
								["id"] = 9000,
								["index"] = 5,
								["type"] = 3,
							},
						},
					},
					["kind"] = "data",
					["report"] = {
						["booleans"] = 0,
						["dropped"] = 0,
						["droppedList"] = {
						},
						["longStrings"] = 0,
						["nodes"] = 13,
						["numbers"] = 8,
						["stringBytes"] = 75,
						["strings"] = 1,
						["tables"] = 4,
						["truncated"] = false,
					},
					["timestamp"] = 1795000000,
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
	["names"] = {
		["kinds"] = {
			["abilities"] = {
				["700003"] = "Test Ability",
				["13975"] = "Test Short Id",
				["103478"] = "Test Long Id",
				["9"] = "Test One Digit Id",
			},
			["classes"] = {
				["2"] = "Test Class",
			},
			["companions"] = {
				["1"] = "Test Companion",
			},
			["enchants"] = {
				["200"] = "Test Enchant",
			},
			["equip_slots"] = {
				["0"] = "Head",
			},
			["items"] = {
				["100001"] = "test item^p",
			},
			["qualities"] = {
				["5"] = "Test Quality",
			},
			["races"] = {
				["1"] = "Test Race^N",
			},
			["sets"] = {
				["500"] = "Test | Set",
			},
			["stats"] = {
				["7"] = "Test Stat",
			},
			["traits"] = {
				["18"] = "Test Trait",
			},
		},
		["meta"] = {
			["apiVersion"] = 101051,
			["gameVersion"] = "eso.live.12.1.7.3318083",
			["language"] = "en",
		},
	},
}
