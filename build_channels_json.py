#!/usr/bin/env python3
"""
Build channels.json from feeds_config.json
Properly handles organization by language + country/region subdivisions
"""

import json
from pathlib import Path
from datetime import datetime
from typing import Dict, List

ROOT_DIR = Path(__file__).parent

def build_channels_json_with_regions():
    """Build channels.json from feeds_config.json with language + country organization"""
    
    feeds_config_path = ROOT_DIR / "feeds_config.json"
    channels_json_path = ROOT_DIR / "channels.json"
    
    if not feeds_config_path.exists():
        print(f"Error: {feeds_config_path} not found")
        return False
    
    try:
        with open(feeds_config_path, encoding='utf-8') as f:
            feeds_config = json.load(f)
        
        # Build channels.json with proper organization
        channels_json = {
            "region": feeds_config.get("region", "Global"),
            "generated_at": int(datetime.now().timestamp()),
            "roku_playback_defaults": feeds_config.get("roku_playback_defaults", {}),
            
            # Organized by language, subdivided by region/country
            "content": {
                "russian": {
                    "language": "Russian",
                    "country": "Russia",
                    "tv_channels": feeds_config.get("tv_channels", []),
                    "webcams": feeds_config.get("webcams", []),
                    "us_webcams": feeds_config.get("local_us_webcams", [])
                },
                "dutch_flemish": {
                    "language": "Dutch / Flemish",
                    "countries": ["Netherlands", "Belgium (Flanders)", "West Flanders"],
                    "tv_channels": feeds_config.get("dutch_tv_channels", []),
                    "subdivisions": organize_dutch_channels(feeds_config.get("dutch_tv_channels", []))
                },
                "french": {
                    "language": "French",
                    "country": "Belgium (Wallonia) / France",
                    "tv_channels": feeds_config.get("french_tv_channels", [])
                }
            },
            
            # Flat lists for backward compatibility with Roku app
            "tv_channels": feeds_config.get("tv_channels", []),
            "webcams": feeds_config.get("webcams", []),
            
            # Legacy keys
            "generation_method": "Built from feeds_config.json with language + country organization"
        }
        
        # Add optional sections if present
        if "local_us_webcams" in feeds_config:
            channels_json["us_webcams"] = feeds_config["local_us_webcams"]
        
        if "dutch_tv_channels" in feeds_config:
            channels_json["dutch_tv_channels"] = feeds_config["dutch_tv_channels"]
        
        if "french_tv_channels" in feeds_config:
            channels_json["french_tv_channels"] = feeds_config["french_tv_channels"]
        
        # Write out channels.json
        with open(channels_json_path, 'w', encoding='utf-8') as f:
            json.dump(channels_json, f, indent=2, ensure_ascii=False)
        
        print_summary(channels_json)
        return True
    
    except Exception as e:
        print(f"Error building channels.json: {e}")
        import traceback
        traceback.print_exc()
        return False


def normalize_channel(channel: Dict) -> Dict:
    """Convert direct_hls_urls to streams format for consistency"""
    normalized = channel.copy()
    
    # If channel has direct_hls_urls but no streams, convert them
    if "direct_hls_urls" in normalized and "streams" not in normalized:
        direct_urls = normalized.pop("direct_hls_urls", [])
        streams = []
        for idx, url in enumerate(direct_urls):
            streams.append({
                "label": f"Stream {idx + 1}",
                "url": url
            })
        normalized["streams"] = streams
    
    return normalized


def organize_dutch_channels(dutch_channels: List[Dict]) -> Dict:
    """Organize Dutch/Flemish channels by country subdivision"""
    
    subdivisions = {
        "netherlands": {
            "country": "Netherlands",
            "channels": []
        },
        "belgium_flanders": {
            "country": "Belgium (Flanders)",
            "regions": {
                "west_flanders": {
                    "region": "West Flanders (West-Vlaanderen)",
                    "cities": ["Bruges", "Kortrijk", "Roeselare"],
                    "channels": []
                },
                "antwerp": {
                    "region": "Antwerp (Antwerpen)",
                    "channels": []
                },
                "other": {
                    "region": "Other Flanders",
                    "channels": []
                }
            }
        }
    }
    
    for channel in dutch_channels:
        # Normalize channel (convert direct_hls_urls to streams)
        channel = normalize_channel(channel)
        
        ch_id = channel.get("id", "").lower()
        ch_name = channel.get("name", "").lower()
        
        # Classify by region
        if "west" in ch_id or "wtv" in ch_id or "focus" in ch_id or "bruges" in ch_name or "kortrijk" in ch_name:
            subdivisions["belgium_flanders"]["regions"]["west_flanders"]["channels"].append(channel)
        elif "antwerp" in ch_name or "atv" in ch_id:
            subdivisions["belgium_flanders"]["regions"]["antwerp"]["channels"].append(channel)
        elif "belgium" in ch_id or "vlaanderen" in ch_name or "flanders" in ch_name:
            subdivisions["belgium_flanders"]["regions"]["other"]["channels"].append(channel)
        else:
            # Default to Netherlands
            subdivisions["netherlands"]["channels"].append(channel)
    
    return subdivisions


def print_summary(channels_json: Dict):
    """Print summary of channels built"""
    
    print("\nSuccessfully built channels.json with language + country organization:\n")
    
    content = channels_json.get("content", {})
    
    for lang_key, lang_data in content.items():
        language = lang_data.get("language", "Unknown")
        
        if lang_key == "russian":
            tv_count = len(lang_data.get("tv_channels", []))
            cam_count = len(lang_data.get("webcams", []))
            print(f"  [{lang_key.upper()}] {language}")
            print(f"    - TV Channels: {tv_count}")
            print(f"    - Webcams: {cam_count}")
        
        elif lang_key == "dutch_flemish":
            countries = lang_data.get("countries", [])
            tv_count = len(lang_data.get("tv_channels", []))
            print(f"  [{lang_key.upper()}] {language}")
            print(f"    - Countries: {', '.join(countries)}")
            print(f"    - Total TV Channels: {tv_count}")
            
            # Show subdivision breakdown
            subdivisions = lang_data.get("subdivisions", {})
            
            # Netherlands
            nl_channels = subdivisions.get("netherlands", {}).get("channels", [])
            if nl_channels:
                print(f"      * Netherlands: {len(nl_channels)} channels")
                for ch in nl_channels[:3]:
                    ch_id = ch.get("id", "?")[:20]
                    print(f"        - {ch_id}")
            
            # Belgium subdivisions
            be_regions = subdivisions.get("belgium_flanders", {}).get("regions", {})
            
            # West Flanders (KEY SECTION)
            wf_channels = be_regions.get("west_flanders", {}).get("channels", [])
            if wf_channels:
                print(f"      * Belgium - West Flanders (West-Vlaanderen): {len(wf_channels)} channels")
                for ch in wf_channels:
                    ch_id = ch.get("id", "?")
                    ch_name = ch.get("name", "?")[:40]
                    streams = len(ch.get("direct_hls_urls", []))
                    print(f"        - [{ch_id}] {ch_name} ({streams} streams)")
            
            # Antwerp
            ant_channels = be_regions.get("antwerp", {}).get("channels", [])
            if ant_channels:
                print(f"      * Belgium - Antwerp (Antwerpen): {len(ant_channels)} channels")
            
            # Other Flanders
            other_channels = be_regions.get("other", {}).get("channels", [])
            if other_channels:
                print(f"      * Belgium - Other Flanders: {len(other_channels)} channels")
        
        elif lang_key == "french":
            country = lang_data.get("country", "Unknown")
            tv_count = len(lang_data.get("tv_channels", []))
            print(f"  [{lang_key.upper()}] {language}")
            print(f"    - Country: {country}")
            print(f"    - TV Channels: {tv_count}")
    
    print(f"\n  File: {ROOT_DIR / 'channels.json'}")
    print("  Format: Organized by language -> country -> region (subdivision)")
    print("  Backward compatible: Old flat lists still present for Roku app\n")


if __name__ == "__main__":
    success = build_channels_json_with_regions()
    exit(0 if success else 1)
