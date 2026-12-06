extends RefCounted
## Publisher details and optional cloud save backend configuration.
## This is the ONLY place the publisher's name, support email, and cloud keys are set;
## the in-game policy (resources/PRIVACY_POLICY.txt) uses {publisher} and {contact} tokens
## filled from here. See README.md > "Publisher details" and "Cloud Save & Login Setup".

## Legal name or studio name of the Google Play developer account that publishes the game.
## Empty: the policy points players to the developer named on the Play store page.
const PUBLISHER_NAME := ""

## Support / privacy contact email (use the same address as the Play listing).
## Empty: the policy points players to the contact email on the Play store page.
const CONTACT_EMAIL := ""

## Cloud Account & Save Backends (Supabase + Firebase dual-cloud sharding & failover).
## Leave empty for 100% on-device accounts + Android Google Auto-Backup.
## When both Supabase and Firebase are filled in, AuthService shards accounts 50/50
## across both backends (100,000+ free MAU and 300,000+ stored player saves) with
## automatic failover if either backend is unreachable.
static var SUPABASE_URL: String = _cloud_key("supabase_url")
static var SUPABASE_ANON_KEY: String = _cloud_key("supabase_anon_key")
static var FIREBASE_API_KEY: String = _cloud_key("firebase_api_key")
static var FIREBASE_PROJECT_ID: String = _cloud_key("firebase_project_id")
static var GOOGLE_WEB_CLIENT_ID: String = _cloud_key("google_web_client_id")

static func supabase_configured() -> bool:
	return SUPABASE_URL.strip_edges() != "" and SUPABASE_ANON_KEY.strip_edges() != ""

static func firebase_configured() -> bool:
	return FIREBASE_API_KEY.strip_edges() != "" and FIREBASE_PROJECT_ID.strip_edges() != ""

static func cloud_configured() -> bool:
	return supabase_configured() or firebase_configured()

static func publisher_line() -> String:
	if PUBLISHER_NAME.strip_edges() != "":
		return PUBLISHER_NAME.strip_edges()
	return "the developer named on the game's Google Play store page"

static func contact_line() -> String:
	if CONTACT_EMAIL.strip_edges() != "":
		return "email %s" % CONTACT_EMAIL.strip_edges()
	return "use the developer contact email shown on the game's Google Play store page"

## Fills the {publisher} and {contact} tokens of a player-facing text.
static func fill(text: String) -> String:
	return text.replace("{publisher}", publisher_line()).replace("{contact}", contact_line())

## Cloud keys live in scripts/data/cloud_keys.gd, which is gitignored.
## Copy cloud_keys.example.gd to cloud_keys.gd and fill it in.
## If the file is missing, every key is empty and saves stay on the device.
const CLOUD_KEYS_PATH := "res://scripts/data/cloud_keys.gd"

static func _cloud_key(id: String) -> String:
	if not ResourceLoader.exists(CLOUD_KEYS_PATH):
		return ""
	var script: Script = load(CLOUD_KEYS_PATH)
	if script == null:
		return ""
	var keys: Dictionary = script.get_script_constant_map().get("KEYS", {})
	return str(keys.get(id, ""))
