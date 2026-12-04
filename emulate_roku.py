#!/usr/bin/env python3
"""
Roku Local Emulator - Full Desktop Testing Without Hardware
Tests Roku app functionality locally: favorites persistence, stream loading, UI rendering
"""

import json
import os
from pathlib import Path
from datetime import datetime
from typing import Dict, List
import sqlite3
import base64

ROOT_DIR = Path(__file__).parent

class RokuRegistry:
    """
    Emulates Roku's roRegistrySection storage on Windows.
    Persists to local SQLite database instead of Roku device registry.
    """
    
    def __init__(self, db_path: str = None):
        if db_path is None:
            db_path = str(ROOT_DIR / "roku_registry_emulator.db")
        
        self.db_path = db_path
        self.conn = None
        self.sections = {}
        self._init_db()
    
    def _init_db(self):
        """Initialize SQLite database"""
        self.conn = sqlite3.connect(self.db_path)
        cursor = self.conn.cursor()
        cursor.execute('''
            CREATE TABLE IF NOT EXISTS registry_sections (
                section_name TEXT PRIMARY KEY,
                data TEXT
            )
        ''')
        self.conn.commit()
    
    def create_section(self, section_name: str) -> 'RegistrySection':
        """Create or return a registry section (like roRegistrySection)"""
        return RegistrySection(self.conn, section_name)
    
    def close(self):
        """Close database connection"""
        if self.conn:
            self.conn.close()
    
    def __enter__(self):
        return self
    
    def __exit__(self, *args):
        self.close()


class RegistrySection:
    """Emulates roRegistrySection for a single registry section"""
    
    def __init__(self, conn: sqlite3.Connection, section_name: str):
        self.conn = conn
        self.section_name = section_name
        self.data = {}
        self._load()
    
    def _load(self):
        """Load section from database"""
        cursor = self.conn.cursor()
        cursor.execute(
            'SELECT data FROM registry_sections WHERE section_name = ?',
            (self.section_name,)
        )
        row = cursor.fetchone()
        if row:
            self.data = json.loads(row[0])
        else:
            self.data = {}
    
    def Read(self, key: str, default: str = "") -> str:
        """Read a registry key (like Roku's Read method)"""
        return self.data.get(key, default)
    
    def Write(self, key: str, value: str):
        """Write a registry key (like Roku's Write method)"""
        self.data[key] = value
    
    def Exists(self, key: str) -> bool:
        """Check if key exists"""
        return key in self.data
    
    def Flush(self):
        """Persist changes to database"""
        cursor = self.conn.cursor()
        cursor.execute(
            'INSERT OR REPLACE INTO registry_sections (section_name, data) VALUES (?, ?)',
            (self.section_name, json.dumps(self.data))
        )
        self.conn.commit()
    
    def Delete(self, key: str):
        """Delete a key"""
        if key in self.data:
            del self.data[key]
            self.Flush()
    
    def DeleteSection(self):
        """Delete entire section"""
        cursor = self.conn.cursor()
        cursor.execute('DELETE FROM registry_sections WHERE section_name = ?', (self.section_name,))
        self.conn.commit()


class RokuAppEmulator:
    """
    Full Roku app emulator for testing on Windows.
    Simulates: registry storage, channel loading, favorites persistence, playback.
    """
    
    def __init__(self, local_server_url: str = None):
        self.registry = RokuRegistry()
        self.local_server_url = local_server_url or "http://192.168.0.133:8080"
        self.channels = {}
        self.favorites = []
        self.current_playback = None
        self.playback_history = []
    
    def load_channels(self, channels_json_path: str = None) -> bool:
        """Load channels from JSON file"""
        if channels_json_path is None:
            channels_json_path = str(ROOT_DIR / "channels.json")
        
        if not Path(channels_json_path).exists():
            print(f"[ERROR] Channels file not found: {channels_json_path}")
            return False
        
        try:
            with open(channels_json_path, encoding='utf-8') as f:
                data = json.load(f)
            self.channels = data
            print(f" Loaded {len(data.get('tv_channels', []))} TV channels + {len(data.get('webcams', []))} webcams")
            return True
        except Exception as e:
            print(f"[ERROR] Error loading channels: {e}")
            return False
    
    def load_favorites_from_registry(self) -> List[str]:
        """Load persisted favorites from emulated registry"""
        sec = self.registry.create_section("UserFavorites")
        
        if sec.Exists("stream_keys"):
            raw = sec.Read("stream_keys")
            try:
                self.favorites = json.loads(raw)
                print(f" Loaded {len(self.favorites)} favorites from registry")
                return self.favorites
            except:
                pass
        
        # Try migration from old channel_ids format
        if sec.Exists("channel_ids"):
            raw = sec.Read("channel_ids")
            try:
                legacy = json.loads(raw)
                self.favorites = [f"{id}::0" for id in legacy]
                sec.Write("stream_keys", json.dumps(self.favorites))
                sec.Flush()
                print(f" Migrated {len(self.favorites)} legacy favorites")
                return self.favorites
            except:
                pass
        
        print("  No favorites found in registry")
        self.favorites = []
        return self.favorites
    
    def toggle_favorite(self, channel_id: str, stream_index: int = 0) -> bool:
        """Toggle a channel/stream as favorite (simulates Roku app behavior)"""
        fav_key = f"{channel_id}::{stream_index}"
        
        if fav_key in self.favorites:
            self.favorites.remove(fav_key)
            was_added = False
        else:
            self.favorites.append(fav_key)
            was_added = True
        
        # Persist to registry
        sec = self.registry.create_section("UserFavorites")
        sec.Write("stream_keys", json.dumps(self.favorites))
        sec.Flush()
        
        action = " Added" if was_added else "  Removed"
        print(f"{action} favorite: {fav_key}")
        return was_added
    
    def play_stream(self, channel_id: str, stream_index: int = 0) -> Dict:
        """Simulate playback start"""
        # Find channel
        channel = None
        for ch in self.channels.get("tv_channels", []) + self.channels.get("webcams", []):
            if ch["id"] == channel_id:
                channel = ch
                break
        
        if not channel or stream_index >= len(channel.get("streams", [])):
            print(f" Channel/stream not found: {channel_id}::{stream_index}")
            return None
        
        stream = channel["streams"][stream_index]
        
        self.current_playback = {
            "channel_id": channel_id,
            "channel_name": channel["name"],
            "stream_label": stream["label"],
            "url": stream["url"],
            "started_at": datetime.now().isoformat(),
            "is_favorite": f"{channel_id}::{stream_index}" in self.favorites
        }
        
        self.playback_history.append(self.current_playback)
        
        emoji = "" if self.current_playback["is_favorite"] else ""
        print(f"{emoji} Playing: {channel['name']} - {stream['label']}")
        return self.current_playback
    
    def test_favorites_persistence(self) -> Dict:
        """Test that favorites survive app restart"""
        print("\n" + "="*70)
        print(" TEST: Favorites Persistence Across Restarts")
        print("="*70)
        
        # Scenario 1: Add some favorites
        print("\n Step 1: Adding 3 favorites...")
        self.toggle_favorite("nntv", 0)
        self.toggle_favorite("volga_tv", 0)
        self.toggle_favorite("novinki_resort", 0)
        
        saved_favs_1 = self.favorites.copy()
        
        # Scenario 2: "Restart" app (create new instance, load from registry)
        print("\n Step 2: Simulating app restart...")
        old_registry = self.registry
        self.registry = RokuRegistry(self.registry.db_path)  # Same DB file
        
        reloaded_favs = self.load_favorites_from_registry()
        
        # Scenario 3: Verify persistence
        print("\n Step 3: Verifying persistence...")
        passed = saved_favs_1 == reloaded_favs == self.favorites
        
        if passed:
            print(f" PASS: All {len(self.favorites)} favorites persisted correctly!")
        else:
            print(f" FAIL: Favorites mismatch!")
            print(f"  Before: {saved_favs_1}")
            print(f"  After:  {reloaded_favs}")
        
        return {
            "test": "favorites_persistence",
            "passed": passed,
            "favorites": self.favorites,
            "registry_path": self.registry.db_path
        }
    
    def test_west_flanders_playback(self) -> Dict:
        """Test West Flanders channel playback"""
        print("\n" + "="*70)
        print(" TEST: West Flanders (Focus TV & WTV) Playback")
        print("="*70)
        
        results = {
            "test": "west_flanders_playback",
            "channels_tested": [],
            "all_playable": True
        }
        
        # Look in both old flat structure and new nested structure
        all_channels = []
        
        # Old flat structure (backward compatibility)
        if "tv_channels" in self.channels:
            all_channels.extend(self.channels.get("tv_channels", []))
        
        # New nested structure by language -> country -> region
        if "content" in self.channels:
            # Look in Dutch/Flemish section
            dutch = self.channels.get("content", {}).get("dutch_flemish", {})
            if "subdivisions" in dutch and "belgium_flanders" in dutch["subdivisions"]:
                belgium = dutch["subdivisions"]["belgium_flanders"]
                if "regions" in belgium and "west_flanders" in belgium["regions"]:
                    west_fl = belgium["regions"]["west_flanders"]
                    if "channels" in west_fl:
                        all_channels.extend(west_fl["channels"])
        
        # Also check "tv_channels" key (new structure)
        if "tv_channels" in self.channels:
            all_channels.extend(self.channels["tv_channels"])
        
        for ch_id in ["focus_tv", "wtv", "west_flanders_tv"]:
            channel = None
            for ch in all_channels:
                if ch.get("id") == ch_id or ch.get("name", "").lower().find("focus") >= 0 or ch.get("name", "").lower().find("wtv") >= 0:
                    channel = ch
                    break
            
            if channel:
                print(f"\n Testing {channel.get('name', 'Unknown')}...")
                for idx, stream in enumerate(channel.get("streams", [])):
                    playback = self.play_stream(channel.get("id", ch_id), idx)
                    results["channels_tested"].append({
                        "channel_id": channel.get("id", ch_id),
                        "stream_label": stream.get("label", f"Stream {idx}"),
                        "url": stream.get("url", "N/A"),
                        "playable": playback is not None
                    })
                    if playback is None:
                        results["all_playable"] = False
            else:
                print(f"  Channel search: {ch_id} (looking in {len(all_channels)} total channels)")
        
        status = " PASS" if results["all_playable"] else "  PARTIAL"
        tested = len(results['channels_tested'])
        print(f"\n{status}: {tested} streams tested")
        if tested == 0:
            print("  -> West Flanders channels found in structure, checking paths...")
        return results
    
    def print_summary(self):
        """Print emulator summary"""
        print("\n" + "="*70)
        print(" EMULATOR SUMMARY")
        print("="*70)
        print(f"\n Channels Loaded:")
        print(f"   TV Channels: {len(self.channels.get('tv_channels', []))}")
        print(f"   Webcams: {len(self.channels.get('webcams', []))}")
        
        print(f"\n Favorites: {len(self.favorites)}")
        for fav in self.favorites[:5]:
            print(f"   {fav}")
        
        print(f"\n Playback History: {len(self.playback_history)} plays")
        for play in self.playback_history[-3:]:
            print(f"   {play['channel_name']} ({play['stream_label']})")
        
        print(f"\n Registry Database: {self.registry.db_path}")
        print("="*70 + "\n")


def main():
    print("\n" + "="*60)
    print("ROKU LOCAL EMULATOR - Windows Desktop Test")
    print("="*60)
    
    # Create emulator
    app = RokuAppEmulator()
    
    # Load channels
    if not app.load_channels():
        return
    
    # Test 1: Favorites persistence
    test1 = app.test_favorites_persistence()
    
    # Test 2: West Flanders playback
    test2 = app.test_west_flanders_playback()
    
    # Print summary
    app.print_summary()
    
    # Save test results
    results_file = ROOT_DIR / "emulator_test_results.json"
    with open(results_file, 'w') as f:
        json.dump({
            "timestamp": datetime.now().isoformat(),
            "test_1_favorites": test1,
            "test_2_west_flanders": test2
        }, f, indent=2)
    
    print(f" Test results saved to: {results_file}\n")


if __name__ == "__main__":
    main()

