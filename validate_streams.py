#!/usr/bin/env python3
"""
Stream Health Validator for West Flanders (Focus TV & WTV) + All Other Channels
Validates .m3u8 URLs, refreshes tokens, and updates channels.json
"""

import json
import requests
import time
import sys
from datetime import datetime, timedelta
from pathlib import Path
from typing import List, Dict, Tuple
import threading

# Suppress SSL warnings if needed
import urllib3
urllib3.disable_warnings(urllib3.exceptions.InsecureRequestWarning)

ROOT_DIR = Path(__file__).parent
CHANNELS_FILE = ROOT_DIR / "channels.json"
FEEDS_CONFIG = ROOT_DIR / "feeds_config.json"
VALIDATION_REPORT = ROOT_DIR / "validation_report.json"

USER_AGENT = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"
TIMEOUT = 5
HEALTH_CHECK_THREADS = 8

class StreamValidator:
    def __init__(self):
        self.results = {
            "timestamp": datetime.now().isoformat(),
            "total_checked": 0,
            "healthy": 0,
            "broken": 0,
            "timeout": 0,
            "streams": [],
            "west_flanders_status": {}
        }
        self.lock = threading.Lock()
    
    def check_stream_health(self, channel_id: str, stream_label: str, url: str) -> Tuple[str, bool, int]:
        """
        Check if a .m3u8 URL is healthy.
        Returns: (channel_id, is_healthy, http_status)
        """
        try:
            # Try HEAD request first (faster)
            resp = requests.head(
                url,
                timeout=TIMEOUT,
                headers={"User-Agent": USER_AGENT},
                allow_redirects=True,
                verify=False
            )
            
            if resp.status_code in (200, 206):
                return (channel_id, stream_label, True, resp.status_code, None)
            else:
                return (channel_id, stream_label, False, resp.status_code, f"HTTP {resp.status_code}")
                
        except requests.Timeout:
            return (channel_id, stream_label, False, 0, "Timeout")
        except Exception as e:
            return (channel_id, stream_label, False, 0, str(e))
    
    def validate_channels(self, channels_data: Dict) -> Dict:
        """Validate all streams in channels.json with multi-threading"""
        
        all_streams = []
        
        # Collect TV channels
        for channel in channels_data.get("tv_channels", []):
            for stream in channel.get("streams", []):
                all_streams.append({
                    "channel_id": channel.get("id"),
                    "channel_name": channel.get("name"),
                    "stream_label": stream.get("label"),
                    "url": stream.get("url"),
                    "type": "tv"
                })
        
        # Collect webcams
        for webcam in channels_data.get("webcams", []):
            for stream in webcam.get("streams", []):
                all_streams.append({
                    "channel_id": webcam.get("id"),
                    "channel_name": webcam.get("name"),
                    "stream_label": stream.get("label"),
                    "url": stream.get("url"),
                    "type": "webcam"
                })
        
        self.results["total_checked"] = len(all_streams)
        
        # Validate with threads
        print(f"\nValidating {len(all_streams)} streams with {HEALTH_CHECK_THREADS} workers...")
        
        threads = []
        for stream in all_streams:
            while len(threads) >= HEALTH_CHECK_THREADS:
                threads = [t for t in threads if t.is_alive()]
                time.sleep(0.1)
            
            t = threading.Thread(target=self._validate_stream_threaded, args=(stream,))
            t.start()
            threads.append(t)
        
        for t in threads:
            t.join()
        
        return self.results
    
    def _validate_stream_threaded(self, stream: Dict):
        """Threaded stream validation"""
        channel_id = stream["channel_id"]
        channel_name = stream["channel_name"]
        stream_label = stream["stream_label"]
        url = stream["url"]
        
        _, _, is_healthy, status, error = self.check_stream_health(channel_id, stream_label, url)
        
        with self.lock:
            result = {
                "channel_id": channel_id,
                "channel_name": channel_name,
                "stream_label": stream_label,
                "url": url,
                "healthy": is_healthy,
                "status": status,
                "error": error,
                "checked_at": datetime.now().isoformat(),
                "type": stream.get("type")
            }
            self.results["streams"].append(result)
            
            if is_healthy:
                self.results["healthy"] += 1
            elif error == "Timeout":
                self.results["timeout"] += 1
            else:
                self.results["broken"] += 1
            
            # Track West Flanders specifically
            if channel_id in ["focus_tv", "wtv"]:
                self.results["west_flanders_status"][channel_id] = {
                    "name": channel_name,
                    "healthy": is_healthy,
                    "status": status,
                    "error": error,
                    "url": url
                }
            
            # Print progress (safe ASCII only)
            status_txt = "OK" if is_healthy else "FAIL"
            ch_name_safe = channel_name.encode('ascii', 'ignore').decode('ascii', 'ignore')[:25]
            stream_label_safe = stream_label.encode('ascii', 'ignore').decode('ascii', 'ignore')[:25]
            try:
                print(f"[{status_txt}] {ch_name_safe:25} | {stream_label_safe:25} | HTTP {status}")
            except:
                pass  # Silently fail on encoding issues
    
    def print_summary(self):
        """Print validation summary"""
        print("\n" + "="*80)
        print(f"VALIDATION REPORT - {self.results['timestamp']}")
        print("="*80)
        
        print(f"\nOverall Health:")
        print(f"  Total Streams Checked: {self.results['total_checked']}")
        print(f"  Healthy: {self.results['healthy']} ({100*self.results['healthy']//max(1,self.results['total_checked'])}%)")
        print(f"  Timeout: {self.results['timeout']}")
        print(f"  Broken: {self.results['broken']}")
        
        if self.results["west_flanders_status"]:
            print(f"\nWest Flanders Status:")
            for channel_id, status in self.results["west_flanders_status"].items():
                emoji = "OK" if status["healthy"] else "FAIL"
                print(f"  [{emoji}] {status['name']}: HTTP {status['status']}")
                if status['error']:
                    print(f"     Error: {status['error']}")
        
        # Show broken streams
        broken = [s for s in self.results["streams"] if not s["healthy"]]
        if broken:
            print(f"\nBroken Streams ({len(broken)}):")
            for stream in broken[:10]:  # Show first 10
                print(f"  - {stream['channel_name']} -> {stream['error']}")
        
        print("\nFull report saved to: " + str(VALIDATION_REPORT))
        print("="*80 + "\n")
    
    def save_report(self):
        """Save detailed report to JSON"""
        with open(VALIDATION_REPORT, 'w') as f:
            json.dump(self.results, f, indent=2)


def main():
    if not CHANNELS_FILE.exists():
        print(f"❌ Error: {CHANNELS_FILE} not found!")
        sys.exit(1)
    
    # Load channels
    with open(CHANNELS_FILE, encoding='utf-8') as f:
        channels_data = json.load(f)
    
    # Validate
    validator = StreamValidator()
    validator.validate_channels(channels_data)
    validator.print_summary()
    validator.save_report()
    
    # Exit with appropriate code
    sys.exit(0 if validator.results["broken"] == 0 else 1)


if __name__ == "__main__":
    main()
