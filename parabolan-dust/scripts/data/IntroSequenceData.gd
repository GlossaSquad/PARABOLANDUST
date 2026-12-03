extends RefCounted
class_name IntroSequenceData

## Time-coded intro sequences from docs/specs/startup_and_transitions.md.
## Normal intro -> AudioManager track "intro" (86.00s).
## Rare intro   -> AudioManager track "rare_intro" (86.38s), never plays on first startup.

const LOGO_PATH: String = "res://assets/logos/logoingame.png"
const LOGO_SHOW_TIME: float = 80.0   # 1:20
const LOGO_LOWER_TIME: float = 84.0  # 1:24

const OS_OPTIONS: Array[Dictionary] = [
	{"id": "nowhere_dos", "label": "NOWHERE-DOS 95 (Standard Boot)", "action": "boot"},
	{"id": "parabolan_unix", "label": "PARABOLAN-UNIX v0.94 (Terminal)", "action": "boot"},
	{"id": "bios_setup", "label": "PARABOLAN BIOS SETUP", "action": "bios"},
]

const STARTUP_MENU_ITEMS: Array[Dictionary] = [
	{"id": "new_game", "label": "New Game"},
	{"id": "continue", "label": "Continue"},
	{"id": "saves", "label": "Saves"},
	{"id": "bios", "label": "BIOS"},
	{"id": "quit", "label": "Quit"},
]

## Normal intro (# normal one in startup_and_transitions.md) paired with intro.ogg
const NORMAL_TRACK: String = "intro"
const NORMAL_BEATS: Array[Dictionary] = [
	{"time": 0.0,  "text": "this is a story about ___"},
	{"time": 6.0,  "text": "he was a warrior in a long gone contry"},
	{"time": 12.0, "text": "with no name"},
	{"time": 17.0, "text": "and no soul"},
	{"time": 24.0, "text": "his people hated him from the blood to the bones", "clear": true},
	{"time": 29.0, "text": "and he was banned for a thousands of years"},
	{"time": 35.0, "text": "of what he done"},
	{"time": 41.0, "text": "and the only thing he wanted"},
	{"time": 44.0 , "text": "was to be forgotten"},
	{"time": 47.0, "text": "his friend from long ago told a story about a place", "clear": true},
	{"time": 53.0, "text": "from no one could return"},
	{"time": 59.5, "text": "with a risk with a high reward"},
	{"time": 65.0, "text": "to find a legendary artifact"},
	{"time": 68.0, "text": "which could be a saviour"},
	{"time": 71.0, "text": "and he went in Nowhere", "clear": true},
	{"time": 74.0, "text": "to find"},
	{"time": 77.0, "text": "legendary"},
]

## Rare intro (# introoo in startup_and_transitions.md) paired with rare intro.ogg
const RARE_TRACK: String = "rare_intro"
const RARE_BEATS: Array[Dictionary] = [
	{"time": 1.0,  "text": "this is a story about ___"},
	{"time": 6.0,  "text": "he heard about legendary game with wild and very original name"},
	{"time": 12.5, "text": "He heard about it"},
	{"time": 16.5, "text": "from an AD"},
	{"time": 23.0, "text": "he surely fell the power and intence", "clear": true},
	{"time": 28.5, "text": "StOOrYteLlIng"},
	{"time": 29.5, "text": "that this game was ready to give"},
	{"time": 39.5, "text": "And then he saw a price... it was big..."},
	{"time": 47.0, "text": "After few years he remembered it", "clear": true},
	{"time": 50.0, "text": "after he saw it"},
	{"time": 52.5, "text": "ON STEAM SALE"},
	{"time": 55.5, "text": "AND HE RAN FOR HIS CREDIT CARD"},
	{"time": 58.5, "text": "BECAUSE AD WAS SOOOO COOL AND IMMERSIVE AND AMAZING"},
	{"time": 61.5, "text": "AND WITH A LOT OF HOURS TO PLAY"},
	{"time": 64.5, "text": "AND AMAZING CHARACTERS TO SEE"},
	{"time": 67.5, "text": "and he bought it."},
	{"time": 71.0, "text": "and this is how his adventure begun in Nowhere", "clear": true},
	{"time": 74.0, "text": "of"},
	{"time": 77.0, "text": "legendary"},
]

static func format_line(raw: String) -> String:
	return raw
