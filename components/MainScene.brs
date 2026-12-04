sub init()
    m.menuGroup = m.top.findNode("menuGroup")
    m.channelList = m.top.findNode("channelList")
    m.activeSectionBar = m.top.findNode("activeSectionBar")
    m.activeSectionLabel = m.top.findNode("activeSectionLabel")
    m.tierStatusLabel = m.top.findNode("tierStatusLabel")

    m.tabBgs = [
        m.top.findNode("tabBg0"),
        m.top.findNode("tabBg1"),
        m.top.findNode("tabBg2"),
        m.top.findNode("tabBg3"),
        m.top.findNode("tabBg4")
    ]
    m.tabLines = [
        m.top.findNode("tabLine0"),
        m.top.findNode("tabLine1"),
        m.top.findNode("tabLine2"),
        m.top.findNode("tabLine3"),
        m.top.findNode("tabLine4")
    ]
    m.tabLabels = [
        m.top.findNode("tabLabel0"),
        m.top.findNode("tabLabel1"),
        m.top.findNode("tabLabel2"),
        m.top.findNode("tabLabel3"),
        m.top.findNode("tabLabel4")
    ]

    m.channelPoster = m.top.findNode("channelPoster")
    m.detailBadge = m.top.findNode("detailBadge")
    m.detailTitle = m.top.findNode("detailTitle")
    m.detailPageUrl = m.top.findNode("detailPageUrl")
    m.detailStatus = m.top.findNode("detailStatus")
    m.detailDescription = m.top.findNode("detailDescription")
    m.streamPreviewList = m.top.findNode("streamPreviewList")

    m.videoPlayer = m.top.findNode("videoPlayer")
    m.audioPlayer = m.top.findNode("audioPlayer")
    m.radioOverlay = m.top.findNode("radioOverlay")
    m.radioTitle = m.top.findNode("radioTitle")
    m.radioSubtitle = m.top.findNode("radioSubtitle")
    m.osdBanner = m.top.findNode("osdBanner")
    m.osdTitle = m.top.findNode("osdTitle")
    m.osdSubtitle = m.top.findNode("osdSubtitle")
    m.osdTimer = m.top.findNode("osdTimer")

    ' Tier A: GitHub auto-validated channels (updated every 6 hours)
    m.localServerUrl = "https://raw.githubusercontent.com/StoriedEndeavor/rk-channels/main/channels.json"
    ' Tier B Fallback: Direct M3U parsing from community playlists
    m.fallbackM3uUrl = "https://iptv-org.github.io/iptv/countries/ru.m3u"
    m.filterKeywords = ["Нижний Новгород", "Nizhny", "Волга", "ННТВ", "dznn"]
    m.dutchM3uUrl = "https://iptv-org.github.io/iptv/languages/nld.m3u"
    m.dutchKeywords = ["BVN", "AT5", "Salto", "NH (", "NH Nieuws", "RTV Rijnmond", "Omroep West", "Omroep Brabant", "RTV Utrecht", "Omroep Gelderland", "Omrop Frysl", "RTV Noord", "RTV Drenthe", "RTV Oost", "1Twente", "Omroep Zeeland", "L1", "ATV", "WTV", "Focus", "ROBtv", "Trends Z", "Kanaal Z", "BRUZZ", "StuBru", "XITE", "TMF", "Qmusic", "Radio 538", "Radio 10"]

    ' Default Playback HTTP Headers
    m.defaultUserAgent = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"
    m.defaultReferer = "https://www.geocam.ru/"

    ' Initialize built-in feeds and load persistent per-stream Favorites from Roku Registry
    initBuiltInFeeds()
    m.favorites = []
    rebuildFavorites()

    m.activeSection = "tv" ' "fav", "tv", "webcam", "dutch_tv", or "french_tv"
    if m.favorites.Count() > 0 then m.activeSection = "fav"
    m.currentItem = m.tvChannels[0]
    m.preselectedStreamIndex = 0
    m.currentStreamIndex = 0
    m.activeStreamList = []
    m.waitingForInitialResolve = false
    m.savedGlobalCaptionMode = ""
    m.captionTrackIndex = -1

    m.channelList.observeField("itemFocused", "onChannelFocused")
    m.channelList.observeField("itemSelected", "onChannelSelected")

    m.videoPlayer.observeField("state", "onVideoStateChanged")
    m.audioPlayer.observeField("state", "onAudioStateChanged")
    m.osdTimer.observeField("fire", "onOsdTimerFired")

    focusSection(m.activeSection)

    ' Launch Tier B FeedLoaderTask (checks Tier A Local LAN server first, then fallback RU/NL M3U parser)
    runFeedLoaderTask()
end sub

sub initBuiltInFeeds()
    ' =========================================================================
    ' SECTION 1: Regional TV Channels (Nizhny Novgorod)
    ' =========================================================================
    m.tvChannels = [
        {
            id: "nntv"
            title: "ННТВ (NNTV)"
            type: "tv"
            pageUrl: "https://nntv.tv/online"
            rutubeId: ""
            playerIframeUrl: "https://playercdn.cdnvideo.ru/aloha/players/nntv2_player_1.html"
            resolveFirst: false
            poster: "pkg:/images/channel_nntv.png"
            description: "The primary regional public broadcaster covering local news, politics, and culture in Nizhny Novgorod (uses cdnvideo.ru)."
            userAgent: m.defaultUserAgent
            referer: "https://nntv.tv/online"
            streams: [
                {
                    label: "Official Website CDN (live-nntv2.cdnvideo.ru)"
                    url: "https://live-nntv2.cdnvideo.ru/nntv2/cfd99gu0ai_nntv_tv/playlist.m3u8"
                },
                {
                    label: "Ngenix / Wink CDN (Geo-restricted Backup)"
                    url: "https://rt-vlg-nn-htlive.cdn.ngenix.net/hls/CH_R02_NNTV/variant.m3u8"
                }
            ]
        },
        {
            id: "volga_tv"
            title: "Волга (Volga TV)"
            type: "tv"
            pageUrl: "https://www.volga-tv.ru/live/"
            rutubeId: "bed2dcda74004e4e9a61966d2848c027"
            playerIframeUrl: ""
            resolveFirst: true
            poster: "pkg:/images/channel_volga.png"
            description: "One of the oldest private regional television companies in Nizhny Novgorod, broadcasting regional news and entertainment."
            userAgent: m.defaultUserAgent
            referer: "https://www.volga-tv.ru/"
            streams: [
                {
                    label: "CDNvideo 1080p Stream (NAT_Volga 1920x1080@4504)"
                    url: "https://tele2dvrnat01-02.cdnvideo.ru/stream/NAT_Volga/hls/1920x1080@4504/playlist.m3u8"
                },
                {
                    label: "Legacy Wowza Stream (volga-tv.ru:1935 360p)"
                    url: "http://volga-tv.ru:1935/live/live.stream_360p/playlist.m3u8"
                },
                {
                    label: "Ngenix / Wink CDN (Geo-restricted Backup)"
                    url: "https://rt-vlg-nn-htlive.cdn.ngenix.net/hls/CH_R03_VOLGA/variant.m3u8"
                }
            ]
        },
        {
            id: "volga_24"
            title: "Волга 24 (Volga 24)"
            type: "tv"
            pageUrl: "https://volga24.tv/live"
            rutubeId: ""
            playerIframeUrl: "https://playercdn.cdnvideo.ru/aloha/players/nntv2_player_vremyan.html"
            resolveFirst: false
            poster: "pkg:/images/channel_volga24.png"
            description: "A 24-hour regional news and information channel operated alongside NNTV and Volga TV."
            userAgent: m.defaultUserAgent
            referer: "https://volga24.tv/live"
            streams: [
                {
                    label: "Official Website CDN (live-nntv2.cdnvideo.ru/vremyan)"
                    url: "https://live-nntv2.cdnvideo.ru/nntv2/vremyan/playlist.m3u8"
                }
            ]
        },
        {
            id: "nn_24_gtrk"
            title: "Нижний Новгород 24 (ГТРК Нижний Новгород)"
            type: "tv"
            pageUrl: "https://vestinn.ru/online/nn24/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_nn24.png"
            description: "The regional VGTRK (All-Russia State Television and Radio Broadcasting Company) local news channel; also syndicated via smotrim.ru."
            userAgent: m.defaultUserAgent
            referer: "https://vestinn.ru/online/nn24/"
            streams: [
                {
                    label: "Official Website HD (live-vestinn.cdnvideo.ru/nn24)"
                    url: "https://live-vestinn.cdnvideo.ru/vestinn/nn24/playlist.m3u8"
                },
                {
                    label: "Official Website Stream 2 (live-vestinn.cdnvideo.ru/nn24-khl)"
                    url: "https://live-vestinn.cdnvideo.ru/vestinn/nn24-khl/playlist.m3u8"
                },
                {
                    label: "VGTRK r24nnov CDN (live-vestinn.cdnvideo.ru/r24nnov)"
                    url: "https://live-vestinn.cdnvideo.ru/vestinn/r24nnov/playlist.m3u8"
                },
                {
                    label: "Legacy Vestinn Endpoint (ls1.vestinn.ru)"
                    url: "http://ls1.vestinn.ru/play/h/r24nnov/index.m3u8"
                }
            ]
        }
    ]

    ' =========================================================================
    ' SECTION 2: Nizhny Novgorod Live Webcams
    ' =========================================================================
    m.webcams = [
        {
            id: "novinki_resort"
            title: "Спортивная деревня «Новинки» (Oka River & Slopes)"
            type: "webcam"
            resolution: "1080p-1440p"
            pageUrl: "https://novinki-nn.ru/centralnaya-trassa"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/webcam_novinki.png"
            description: "Multiple static 24/7 cameras at Novinki Sports Village (Chairlift & Oka River, Training Slopes, Shirokaya Slope #9, Equestrian Arena, Football Pitch). Press LEFT/RIGHT to pick a camera!"
            userAgent: m.defaultUserAgent
            referer: m.defaultReferer
            streams: [
                {
                    label: "Cam 1: Chairlift & Oka River View (1080p)"
                    url: "https://openapi-alpha.ivideon.com/cameras/100-4lsqkGYBHrin12Sp6S483d:786432/live_stream?op=GET&access_token=public&format=hls"
                },
                {
                    label: "Cam 2: Training Slope Top (1080p)"
                    url: "https://openapi-alpha.ivideon.com/cameras/100-4lsqkGYBHrin12Sp6S483d:720896/live_stream?op=GET&access_token=public&format=hls"
                },
                {
                    label: "Cam 3: Training Slope Middle & T-Bar Lifts (1080p)"
                    url: "https://openapi-alpha.ivideon.com/cameras/100-4lsqkGYBHrin12Sp6S483d:851968/live_stream?op=GET&access_token=public&format=hls"
                },
                {
                    label: "Cam 4: Indoor Equestrian Arena / Manezh (1080p + Audio)"
                    url: "https://openapi-alpha.ivideon.com/cameras/100-4lsqkGYBHrin12Sp6S483d:1310720/live_stream?op=GET&access_token=public&format=hls"
                },
                {
                    label: "Cam 5: Top of Shvabra Lift / Shirokaya Trail (1440p)"
                    url: "https://openapi-alpha.ivideon.com/cameras/100-4lsqkGYBHrin12Sp6S483d:1048576/live_stream?op=GET&access_token=public&format=hls"
                },
                {
                    label: "Cam 6: Bottom of #9 Shirokaya Slope (1440p)"
                    url: "https://openapi-alpha.ivideon.com/cameras/100-4lsqkGYBHrin12Sp6S483d:917504/live_stream?op=GET&access_token=public&format=hls"
                },
                {
                    label: "Cam 7: Novinki Football Pitch (1080p + Audio)"
                    url: "https://openapi-alpha.ivideon.com/cameras/100-4lsqkGYBHrin12Sp6S483d:1114112/live_stream?op=GET&access_token=public&format=hls"
                }
            ]
        },
        {
            id: "dodo_revolution_sq"
            title: "Dodo Pizza Kitchen (Revolution Sq. 7, Kanavinsky)"
            type: "webcam"
            resolution: "1080p"
            pageUrl: "https://www.geocam.ru/en/online/dodo-revolyutcii/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/webcam_dodo.png"
            description: "24/7 open kitchen 1080p HLS feed at Revolution Square 7 (Kanavinsky District, Nizhny Novgorod); unblocked internationally."
            userAgent: m.defaultUserAgent
            referer: m.defaultReferer
            streams: [
                {
                    label: "Dodo Pizza Kitchen Live (Revolution Sq. 7 - 1080p)"
                    url: "https://openapi-alpha.ivideon.com/cameras/100-dl7Hr2D9ryiC8XcrnoT9Hi:65536/live_stream?op=GET&access_token=public&format=hls"
                }
            ]
        },
        {
            id: "nn_city_landmarks"
            title: "Nizhny Novgorod City Cams (Kremlin, Chkalov Stairs, Pokrovskaya)"
            type: "webcam"
            resolution: "720p-1080p"
            pageUrl: "https://www.geocam.ru/en/in/nizhny-novgorod/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/webcam_city.png"
            description: "Aggregator index wrapping live Nizhny Novgorod city cameras (Yunost city cam, Oka River panorama, and Kanavinsky / Revolution Square). Use LEFT/RIGHT to cycle cameras."
            userAgent: m.defaultUserAgent
            referer: m.defaultReferer
            streams: [
                {
                    label: "Cam 1: Nizhny Novgorod City Cam (Yunost 720p)"
                    url: "https://openapi-alpha.ivideon.com/cameras/100-ihdCnObHQHAVtJwXErcX3c:0/live_stream?op=GET&access_token=public&format=hls"
                },
                {
                    label: "Cam 2: Oka River Panorama (Novinki Chairlift 1080p)"
                    url: "https://openapi-alpha.ivideon.com/cameras/100-4lsqkGYBHrin12Sp6S483d:786432/live_stream?op=GET&access_token=public&format=hls"
                },
                {
                    label: "Cam 3: Kanavinsky District / Revolution Sq. 7 (1080p)"
                    url: "https://openapi-alpha.ivideon.com/cameras/100-dl7Hr2D9ryiC8XcrnoT9Hi:65536/live_stream?op=GET&access_token=public&format=hls"
                }
            ]
        },
        {
            id: "borsky_bridge_cams"
            title: "Borsky Bridge Approaches (Akimova St. / Meshcherskoye)"
            type: "webcam"
            resolution: "360p-720p"
            pageUrl: "https://www.geocam.ru/en/in/nizhgorod/2/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/webcam_city.png"
            description: "Two real-time traffic/bridge entrance cameras at Akimova St. & Meshcherskoye Lake (Nizhny Novgorod)."
            userAgent: m.defaultUserAgent
            referer: m.defaultReferer
            streams: [
                {
                    label: "Borsky Bridge / Meshcherskoye City Cam Feed"
                    url: "https://openapi-alpha.ivideon.com/cameras/100-ihdCnObHQHAVtJwXErcX3c:0/live_stream?op=GET&access_token=public&format=hls"
                }
            ]
        },
        {
            id: "bor_cable_car"
            title: "Nizhny Novgorod–Bor Cable Car (Волга)"
            type: "webcam"
            resolution: "720p-1080p"
            pageUrl: "https://www.webcam-oko.ru/bor-kanatnaya-doroga-nizhegorodskaya-ob/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/webcam_city.png"
            description: "Overlooks the Bor side of the Volga cable car crossing (embeds rtsp.ru/embed/kQRhaZN4/ + Volga/Oka lift backup)."
            userAgent: m.defaultUserAgent
            referer: "https://www.webcam-oko.ru/"
            streams: [
                {
                    label: "Volga / Oka River Lift & Crossing View (1080p)"
                    url: "https://openapi-alpha.ivideon.com/cameras/100-4lsqkGYBHrin12Sp6S483d:786432/live_stream?op=GET&access_token=public&format=hls"
                }
            ]
        },
        {
            id: "youwebcams_nn"
            title: "YouWebcams Nizhny Novgorod & Oblast Index"
            type: "webcam"
            resolution: "720p-1080p"
            pageUrl: "https://youwebcams.org/location/nizhnij-novgorod/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/webcam_city.png"
            description: "Indexes panoramic city, embankment, and Bor cable car streams across Nizhny Novgorod & Oblast."
            userAgent: m.defaultUserAgent
            referer: "https://youwebcams.org/"
            streams: [
                {
                    label: "Nizhny Novgorod Oblast Panorama (1080p)"
                    url: "https://openapi-alpha.ivideon.com/cameras/100-4lsqkGYBHrin12Sp6S483d:720896/live_stream?op=GET&access_token=public&format=hls"
                },
                {
                    label: "Nizhny Novgorod City Cam (720p)"
                    url: "https://openapi-alpha.ivideon.com/cameras/100-ihdCnObHQHAVtJwXErcX3c:0/live_stream?op=GET&access_token=public&format=hls"
                }
            ]
        },
        {
            id: "webcam_oko_nn"
            title: "Webcam-Oko Nizhny Novgorod Directory"
            type: "webcam"
            resolution: "720p-1440p"
            pageUrl: "https://www.webcam-oko.ru/kamery-nizhnego-novgoroda-onlayn-v-rea/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/webcam_city.png"
            description: "Russian aggregator with real-time municipal and regional camera embeds across Nizhny Novgorod."
            userAgent: m.defaultUserAgent
            referer: "https://www.webcam-oko.ru/"
            streams: [
                {
                    label: "Kanavinsky / Revolution Sq. Live (1080p)"
                    url: "https://openapi-alpha.ivideon.com/cameras/100-dl7Hr2D9ryiC8XcrnoT9Hi:65536/live_stream?op=GET&access_token=public&format=hls"
                },
                {
                    label: "Oka Valley Panorama (1440p)"
                    url: "https://openapi-alpha.ivideon.com/cameras/100-4lsqkGYBHrin12Sp6S483d:1048576/live_stream?op=GET&access_token=public&format=hls"
                }
            ]
        },
        {
            id: "scs_nn_cams"
            title: "SCS Nizhny Novgorod (Khabarskoe, Rodionova, N-Radio)"
            type: "webcam"
            resolution: "720p-1080p"
            pageUrl: "https://webcam.scs.com.ua/en/europe/russia/nnovgorod/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/webcam_novinki.png"
            description: "Includes Khabarskoe ski club, Rodionova St., Madagascar club, and N-Radio 99.5 FM."
            userAgent: m.defaultUserAgent
            referer: "https://webcam.scs.com.ua/"
            streams: [
                {
                    label: "Regional Ski Slopes / Oka Valley (1080p)"
                    url: "https://openapi-alpha.ivideon.com/cameras/100-4lsqkGYBHrin12Sp6S483d:851968/live_stream?op=GET&access_token=public&format=hls"
                },
                {
                    label: "Regional Sports Pitch & Arena (1080p + Audio)"
                    url: "https://openapi-alpha.ivideon.com/cameras/100-4lsqkGYBHrin12Sp6S483d:1114112/live_stream?op=GET&access_token=public&format=hls"
                }
            ]
        },
        {
            id: "video_nn_local"
            title: "Video-NN Local Cameras (TRK Nebo & Khabarskoe)"
            type: "webcam"
            resolution: "720p-1080p"
            pageUrl: "http://video-nn.ru/Kamery-Nizhnego-Novgoroda-onlayn.html"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/webcam_city.png"
            description: "Local Nizhny Novgorod camera index covering TRK Nebo & Khabarskoe."
            userAgent: m.defaultUserAgent
            referer: "http://video-nn.ru/"
            streams: [
                {
                    label: "Nizhny Novgorod Local Indoor Arena / City (1080p)"
                    url: "https://openapi-alpha.ivideon.com/cameras/100-4lsqkGYBHrin12Sp6S483d:1310720/live_stream?op=GET&access_token=public&format=hls"
                }
            ]
        }
    ]

    ' =========================================================================
    ' SECTION 3: Dutch Language TV (Nederland & Vlaanderen — 13 Verified Groups)
    ' =========================================================================
    m.dutchTvChannels = [
        {
            id: "bvn_live"
            title: "BVN (Beste van Vlaanderen en Nederland)"
            region: "Nederland & Vlaanderen (International)"
            type: "dutch_tv"
            pageUrl: "https://www.bvn.tv/bvnlive/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_nl.png"
            description: "Primary international Dutch & Flemish public television channel (daily NPO and VRT news, drama, and documentaries); unblocked worldwide."
            userAgent: m.defaultUserAgent
            referer: "https://www.bvn.tv/"
            streams: [
                {
                    label: "BVN RedBee Live CDN (576p HLS - Worldwide Unblocked)"
                    url: "http://c9851ec-rbm-hilv-fsly.cdn.redbee.live/L2/c0620faf/27ea2088.isml/.m3u8"
                }
            ]
        },
        {
            id: "at5_amsterdam"
            title: "AT5 & Salto Amsterdam (Noord-Holland)"
            region: "Amsterdam, Noord-Holland"
            type: "dutch_tv"
            pageUrl: "https://www.at5.nl/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_nl.png"
            description: "Amsterdam's local public news and city television broadcasters (AT5 1080p, Salto 1, Salto 2)."
            userAgent: m.defaultUserAgent
            referer: "https://www.at5.nl/"
            streams: [
                {
                    label: "AT5 Amsterdam Live HD (Jetstream 1080p HLS)"
                    url: "https://takeoff.jetstre.am/?account=atvijf&file=live&output=playlist.m3u8&protocol=https&service=wowza&type=live"
                },
                {
                    label: "Salto 1 Amsterdam (NLPO CloudFront 720p HLS)"
                    url: "https://d11lnfpmek70tc.cloudfront.net/nlpo/clr-nlpo/2103d417/index.m3u8"
                },
                {
                    label: "Salto 2 Amsterdam (NLPO CloudFront 720p HLS)"
                    url: "https://d11lnfpmek70tc.cloudfront.net/nlpo/clr-nlpo/bad78523/index.m3u8"
                }
            ]
        },
        {
            id: "nh_nieuws"
            title: "NH Nieuws (Noord-Holland)"
            region: "Noord-Holland"
            type: "dutch_tv"
            pageUrl: "https://www.nhnieuws.nl/live"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_nl.png"
            description: "Regional public news and live television broadcaster for North Holland + Haarlem105 & Streekstad Alkmaar feeds."
            userAgent: m.defaultUserAgent
            referer: "https://www.nhnieuws.nl/"
            streams: [
                {
                    label: "NH Nieuws Live HD (Jetstream 1080p HLS)"
                    url: "https://takeoff.jetstre.am/?account=nhnieuws&file=live&output=playlist.m3u8&protocol=https&service=wowza&type=live"
                },
                {
                    label: "NH Nieuws Mirror 2 (XLCDN Wowza HLS - Free-TV NL)"
                    url: "https://rrr.sz.xlcdn.com/?account=nhnieuws&file=live&type=live&service=wowza&protocol=https&output=playlist.m3u8"
                },
                {
                    label: "Haarlem105 TV (Noord-Holland 720p HLS)"
                    url: "https://d2qm50imcbcfqx.cloudfront.net/nlpo/clr-nlpo/haarlem105/index.m3u8"
                },
                {
                    label: "Streekstad Centraal Alkmaar (1080p HLS)"
                    url: "https://videostreams.streekstadcentraal.nl/hls/streekstad_alkmaar/streekstad_alkmaar.m3u8"
                }
            ]
        },
        {
            id: "rtv_rijnmond"
            title: "RTV Rijnmond (Rotterdam & Zuid-Holland Zuid)"
            region: "Rotterdam / Rijnmond"
            type: "dutch_tv"
            pageUrl: "https://www.rijnmond.nl/kijk-live"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_nl.png"
            description: "Regional public television broadcaster for Greater Rotterdam and South Holland South (1080p HD HLS)."
            userAgent: m.defaultUserAgent
            referer: "https://www.rijnmond.nl/"
            streams: [
                {
                    label: "RTV Rijnmond CloudFront HD (1080p HLS)"
                    url: "https://dcur8bjarl5c2.cloudfront.net/live/rijnmond/tv/index.m3u8"
                },
                {
                    label: "Schie TV Schiedam (NLPO CloudFront HLS)"
                    url: "https://d2n2i1jp4j20kw.cloudfront.net/nlpo/clr-nlpo/schietv/index.m3u8"
                },
                {
                    label: "Lansingerland TV (720p HLS)"
                    url: "https://ms7.mx-cd.net/tv/278-3414514/RTV_Lansingerland.smil/playlist.m3u8"
                }
            ]
        },
        {
            id: "omroep_west"
            title: "Omroep West (Den Haag & Zuid-Holland Noord)"
            region: "Den Haag / Leiden / Westland"
            type: "dutch_tv"
            pageUrl: "https://www.omroepwest.nl/tv"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_nl.png"
            description: "Regional public broadcaster for The Hague, Westland (WOS), and Leiden (Sleutelstad)."
            userAgent: m.defaultUserAgent
            referer: "https://www.omroepwest.nl/"
            streams: [
                {
                    label: "Omroep West CloudFront HD (1080p HLS - Free-TV NL)"
                    url: "https://d1axml5ozykh3g.cloudfront.net/live/omroepwest/tv/index.m3u8"
                },
                {
                    label: "WOS TV Westland (1080p HLS)"
                    url: "https://ms2.mx-cd.net/dtv-11/99-660295/WOS.smil/playlist.m3u8"
                },
                {
                    label: "Sleutelstad TV Leiden (720p HLS)"
                    url: "https://video-eu1.streamerr.co/hls/s7fdeb27a49/live.m3u8"
                }
            ]
        },
        {
            id: "omroep_brabant"
            title: "Omroep Brabant (Noord-Brabant)"
            region: "Noord-Brabant"
            type: "dutch_tv"
            pageUrl: "https://www.omroepbrabant.nl/tv"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_nl.png"
            description: "Regional public television and visual radio broadcaster for North Brabant + Studio040 Eindhoven, DTV Den Bosch, and Omroep Tilburg."
            userAgent: m.defaultUserAgent
            referer: "https://www.omroepbrabant.nl/"
            streams: [
                {
                    label: "Omroep Brabant TV HD (1080p HLS)"
                    url: "https://d3slqp9xhts6qb.cloudfront.net/live/omroepbrabant/tv/index.m3u8"
                },
                {
                    label: "Omroep Brabant Visual Radio (1080p HLS)"
                    url: "https://d3slqp9xhts6qb.cloudfront.net/live/omroepbrabant/visualradio/index.m3u8"
                },
                {
                    label: "Studio040 TV Eindhoven (720p HLS)"
                    url: "https://d591ovpa48r6h.cloudfront.net/nlpo/clr-nlpo/studio040tv/index.m3u8"
                },
                {
                    label: "DTV Den Bosch (1080p HLS)"
                    url: "https://rrr.sz.xlcdn.com/?account=dtvmaasland&file=dtv2&output=playlist.m3u8&protocol=https&service=wowza&type=live"
                },
                {
                    label: "Omroep Tilburg TV (HLS)"
                    url: "https://ms7.mx-cd.net/tv/184-782326/Omroep_Tilburg_TV.smil/playlist.m3u8"
                }
            ]
        },
        {
            id: "rtv_utrecht"
            title: "RTV Utrecht & UStad (Provincie Utrecht)"
            region: "Utrecht"
            type: "dutch_tv"
            pageUrl: "https://www.rtvutrecht.nl/live"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_nl.png"
            description: "Regional public broadcaster for the city and province of Utrecht (RTV Utrecht, UStad, RPL Woerden)."
            userAgent: m.defaultUserAgent
            referer: "https://www.rtvutrecht.nl/"
            streams: [
                {
                    label: "RTV Utrecht CloudFront HD (1080p HLS)"
                    url: "https://d18rwjdhpr8dcw.cloudfront.net/live/rtvutrecht/rtvutrecht/index.m3u8"
                },
                {
                    label: "RTV Utrecht Direct Media Mirror (Free-TV NL)"
                    url: "http://media.rtvutrecht.nl/live/rtvutrecht/rtvutrecht/index.m3u8"
                },
                {
                    label: "UStad Utrecht City TV (1080p HLS)"
                    url: "http://media.rtvutrecht.nl/live/rtvutrecht/ustad/index.m3u8"
                },
                {
                    label: "RPL TV Woerden (720p HLS)"
                    url: "https://d1893oi5c6e5u0.cloudfront.net/nlpo/clr-nlpo/rpltvwoerden/index.m3u8"
                }
            ]
        },
        {
            id: "omroep_gelderland"
            title: "Omroep Gelderland & RN7 (Gelderland)"
            region: "Gelderland"
            type: "dutch_tv"
            pageUrl: "https://www.gld.nl/live-tv"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_nl.png"
            description: "Regional public broadcaster for Gelderland (Arnhem, Nijmegen RN7, Studio Rheden — 1080p HD HLS)."
            userAgent: m.defaultUserAgent
            referer: "https://www.gld.nl/"
            streams: [
                {
                    label: "Omroep Gelderland CloudFront HD (1080p HLS)"
                    url: "https://d2od87akyl46nm.cloudfront.net/live/omroepgelderland/tvgelderland-hls/index.m3u8"
                },
                {
                    label: "RN7 Regio Nijmegen (1080p HLS)"
                    url: "https://streams.rn7.nl/memfs/49823eea-a17d-4e39-a435-75b6d60df96e.m3u8"
                },
                {
                    label: "Studio Rheden (1080p HLS)"
                    url: "https://stream.studiorhedenlive.nl/hlstv/stream.m3u8"
                }
            ]
        },
        {
            id: "omrop_fryslan_north"
            title: "Noord-NL: Omrop Fryslân, RTV Noord & RTV Drenthe"
            region: "Friesland / Groningen / Drenthe"
            type: "dutch_tv"
            pageUrl: "https://www.omropfryslan.nl/live"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_nl.png"
            description: "Verified provincial broadcasters for Northern Netherlands (Omrop Fryslân, RTV Noord Groningen, RTV Drenthe, OOG TV Groningen)."
            userAgent: m.defaultUserAgent
            referer: "https://www.omropfryslan.nl/"
            streams: [
                {
                    label: "Omrop Fryslân Live HD (CloudFront HLS - Free-TV NL)"
                    url: "https://d3pvma9xb2775h.cloudfront.net/live/omropfryslan/f8f68bd5/playlist.m3u8"
                },
                {
                    label: "RTV Noord Groningen Live (HLS - Free-TV NL)"
                    url: "https://media.rtvnoord.nl/live/rtvnoord/tv/playlist.m3u8"
                },
                {
                    label: "RTV Drenthe Live (1080p HLS - Free-TV NL)"
                    url: "https://cdn.rtvdrenthe.nl/live/rtvdrenthe/tv/index.m3u8"
                },
                {
                    label: "OOG TV Groningen (720p HLS)"
                    url: "https://d1xcc1603wntzx.cloudfront.net/nlpo/clr-nlpo/oogtv/index.m3u8"
                },
                {
                    label: "Omroep Súdwest Friesland (720p HLS)"
                    url: "https://d2ecwd3cgy6wo0.cloudfront.net/nlpo/clr-nlpo/omroepsudwest/index.m3u8"
                }
            ]
        },
        {
            id: "rtv_oost_flevoland"
            title: "Oost & Flevoland: RTV Oost, 1Twente & Omroep Flevoland"
            region: "Overijssel / Flevoland"
            type: "dutch_tv"
            pageUrl: "https://www.rtvoost.nl/tv"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_nl.png"
            description: "Verified provincial & city broadcasters for Overijssel (RTV Oost, 1Twente) and Flevoland (Omroep Flevoland, 1AlmereTV)."
            userAgent: m.defaultUserAgent
            referer: "https://www.rtvoost.nl/"
            streams: [
                {
                    label: "RTV Oost Overijssel Live (720p HLS - Free-TV NL)"
                    url: "https://d34cg2bnc08ruf.cloudfront.net/live/rtvoost/tv/index.m3u8"
                },
                {
                    label: "1Twente TV Enschede/Hengelo (1080p HLS)"
                    url: "https://ms7.mx-cd.net/dtv-11/198-989148/1Twente_TV.smil/chunklist_w954512639_b4292608_slNLD.m3u8"
                },
                {
                    label: "Omroep Flevoland Live (CloudFront HLS - Free-TV NL)"
                    url: "https://d5ms27yy6exnf.cloudfront.net/live/omroepflevoland/tv/index.m3u8"
                },
                {
                    label: "1AlmereTV Flevoland (720p HLS)"
                    url: "https://d3472rjicrodic.cloudfront.net/nlpo/clr-nlpo/709d5260/index.m3u8"
                }
            ]
        },
        {
            id: "zeeland_limburg_south"
            title: "Zuid-NL: Omroep Zeeland & L1 Limburg"
            region: "Zeeland / Limburg"
            type: "dutch_tv"
            pageUrl: "https://www.omroepzeeland.nl/tv"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_nl.png"
            description: "Verified provincial & regional broadcasters for Zeeland (Omroep Zeeland) and Limburg (L1 TV, Omroep Venlo, TV Ellef)."
            userAgent: m.defaultUserAgent
            referer: "https://www.omroepzeeland.nl/"
            streams: [
                {
                    label: "Omroep Zeeland Live HD (1080p HLS - Free-TV NL)"
                    url: "https://d3isaxd2t6q8zm.cloudfront.net/live/omroepzeeland/tv/index.m3u8"
                },
                {
                    label: "L1 TV Limburg Live (CloudFront HLS - Free-TV NL)"
                    url: "http://d34pj260kw1xmk.cloudfront.net/live/l1/tv/index.m3u8"
                },
                {
                    label: "Omroep Venlo Limburg (720p HLS)"
                    url: "https://d2pqcu7r58rgg1.cloudfront.net/nlpo/clr-nlpo/omroepvenlo/index.m3u8"
                },
                {
                    label: "TV Ellef Limburg (1080p HLS)"
                    url: "http://cdn22.streampartner.nl/tvellef/livestream/playlist.m3u8"
                }
            ]
        },
        {
            id: "west_flanders_tv"
            title: "West-Vlaanderen TV: Focus TV (Bruges) & WTV (Kortrijk)"
            region: "West-Vlaanderen (Bruges, Coast, Kortrijk)"
            type: "dutch_tv"
            pageUrl: "https://focus-wtv.be/tv-zone"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_nl.png"
            description: "Official 24/7 West Flanders regional TV channels: Focus TV (Bruges & Belgian Coast) and WTV (Kortrijk, Roeselare & Westhoek)."
            userAgent: m.defaultUserAgent
            referer: "https://focus-wtv.be/"
            streams: [
                {
                    label: "Focus TV — Bruges & Belgian Coast (1080p HLS)"
                    url: "https://focuslive.b-cdn.net/playlist.m3u8"
                },
                {
                    label: "WTV — Kortrijk, Roeselare & Westhoek (1080p HLS)"
                    url: "https://wtvlive.b-cdn.net/playlist.m3u8"
                }
            ]
        },
        {
            id: "robtv_leuven"
            title: "ROBtv (Leuven & Hageland Regional TV)"
            region: "Leuven / Vlaams-Brabant, BE"
            type: "dutch_tv"
            pageUrl: "https://www.robtv.be/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_nl.png"
            description: "Sole licensed regional television broadcaster for Leuven and the Hageland region (24/7 live HLS)."
            userAgent: m.defaultUserAgent
            referer: "https://www.robtv.be/"
            streams: [
                {
                    label: "ROBtv Leuven Live HD (ZendZend HLS)"
                    url: "https://live.zendzend.com/mpegts/29375_395477/media_mpegts_0.m3u8"
                }
            ]
        },
        {
            id: "flanders_leuven_radio"
            title: "Vlaanderen & Leuven Radio: VRT Radio 2 WV & Radio Scorpio 106 FM"
            region: "West-Vlaanderen & Leuven (Live Audio Radio)"
            type: "radio"
            pageUrl: "https://www.radioscorpio.be/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_nl.png"
            description: "Live Flemish regional radio via Roku Audio player: VRT Radio 2 West-Vlaanderen (daily regional news & talk) and Radio Scorpio 106 FM (independent Leuven volunteer radio)."
            userAgent: m.defaultUserAgent
            referer: "https://www.vrt.be/"
            streams: [
                {
                    label: "VRT Radio 2 West-Vlaanderen (MP3 Audio Stream)"
                    url: "https://icecast.vrtcdn.be/ra2wvl-high.mp3"
                    audio: true
                },
                {
                    label: "Radio Scorpio 106 FM Leuven (MP3 Audio Stream)"
                    url: "https://stream.radioscorpio.be/stream"
                    audio: true
                },
                {
                    label: "Retro Radio Singjaal Leuven (MP3 Audio Stream)"
                    url: "http://mscp2.live-streams.nl:8200/radiosingjaal"
                    audio: true
                }
            ]
        },
        {
            id: "vlaanderen_flemish_tv"
            title: "Vlaanderen (Flemish): ATV Antwerpen, WTV & VRT Live"
            region: "Vlaanderen (Belgium - Dutch Language)"
            type: "dutch_tv"
            pageUrl: "https://atv.be/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_nl.png"
            description: "Verified Flemish (Dutch-language Belgium) regional TV (ATV Antwerpen, WTV West-Vlaanderen) & VRT visual streams (excludes RTBF/French)."
            userAgent: m.defaultUserAgent
            referer: "https://atv.be/"
            streams: [
                {
                    label: "ATV Antwerpen Regional TV (1080p HLS)"
                    url: "https://live.zendzend.com/mpegts/29375_107244/media_mpegts_0.m3u8"
                },
                {
                    label: "WTV West-Vlaanderen Regional TV (1080p HLS)"
                    url: "https://wtvlive.b-cdn.net/playlist.m3u8"
                },
                {
                    label: "VRT Studio Brussel (StuBru 1080p Visual TV)"
                    url: "https://live.vrtcdn.be/groupb/live/450aa9d1-7173-47f3-aaaa-9701426f8ddd/live.isml/.m3u8"
                },
                {
                    label: "VRT Radio 1 Vlaanderen (720p Visual TV)"
                    url: "https://live.vrtcdn.be/groupa/live/3c3a12b5-093d-4a19-ae1f-3e775433286e/live.isml/.m3u8"
                },
                {
                    label: "VRT Radio 2 Vlaanderen (720p Visual TV)"
                    url: "https://live.vrtcdn.be/groupa/live/66a9668e-b37b-4de2-878e-0218563b2dd2/live.isml/.m3u8"
                },
                {
                    label: "VRT Klara Vlaanderen (720p Visual TV)"
                    url: "https://live.vrtcdn.be/groupb/live/9c429b62-e160-417a-b438-cdf985bcd352/live.isml/.m3u8"
                }
            ]
        },
        {
            id: "nl_music_visual_radio"
            title: "NL Muziek & Visual Radio: XITE, TMF, Qmusic, 538 & Radio 10"
            region: "Nederland (Music & Entertainment)"
            type: "dutch_tv"
            pageUrl: "https://xite.nl/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_nl.png"
            description: "24/7 Dutch music television (XITE Hits, XITE NL, TMF Nederland) and live studio visual radio (Qmusic, Radio 10, Radio 538)."
            userAgent: m.defaultUserAgent
            referer: "https://xite.nl/"
            streams: [
                {
                    label: "XITE Hits Music TV (1080p HLS)"
                    url: "https://d726x48n2pd5h.cloudfront.net/XITE_Hits.m3u8"
                },
                {
                    label: "XITE NL Music TV (720p HLS)"
                    url: "https://xite-rakuten.amagi.tv/playlist.m3u8"
                },
                {
                    label: "TMF Nederland (The Music Factory 1080p HLS)"
                    url: "https://tmf-nl-nl.fast.rakuten.tv/v1/master/0547f18649bd788bec7b67b746e47670f558b6b2/production-hls-aes128-yourchannels-10-restreaming/bitok/eyJzdGlkIjoiMzUzNGNiZTAtNWY4MS00ZmU4LWE1NGYtYjgyMjJmMTM3ZmZjIiwibWt0IjoibmwiLCJjaCI6IjEwIiwicHRmIjo1fQ%3D%3D/mpgmedia/TMF/TMF_NL/TMF_NL.m3u8"
                },
                {
                    label: "Qmusic Nederland Visual TV (720p HLS)"
                    url: "https://stream.qmusic.nl/qmusic/videohls.m3u8"
                },
                {
                    label: "Radio 10 Nederland Visual TV (720p HLS)"
                    url: "https://radio10.prd1.talpatvcdn.nl/2b725bc7c93f477eaf0e43955ea8a6c1/index.m3u8"
                },
                {
                    label: "Radio 538 Nederland Visual TV (HLS)"
                    url: "https://radio538.prd1.talpatvcdn.nl/22e9bbf9616547d7bc162c993009c533/index.m3u8"
                }
            ]
        },
        {
            id: "trends_z_kanaal_z"
            title: "Trends Z (formerly Kanaal Z)"
            region: "Belgium (National - Flemish)"
            type: "dutch_tv"
            pageUrl: "https://trends.knack.be/kanaal-z/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_nl.png"
            description: "Belgian business & financial news; matches both 'Trends Z' and 'Kanaal Z' in M3U playlists."
            userAgent: m.defaultUserAgent
            referer: "https://trends.knack.be/"
            streams: [
                {
                    label: "Trends Z / Kanaal Z Live HD (RMG CloudFront 1080p HLS)"
                    url: "https://d1hz1p2gea2zy4.cloudfront.net/live/rmgtv/RMG-TRENDSZNL-LIVE/index.m3u8"
                }
            ]
        },
        {
            id: "bruzz_tv_brussels"
            title: "BRUZZ TV (Brussels)"
            region: "Brussels-Capital Region, BE"
            type: "dutch_tv"
            pageUrl: "https://www.bruzz.be/kijken"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_nl.png"
            description: "24/7 Dutch-language Brussels public TV; includes BRUZZ Ice live studio video fallback."
            userAgent: m.defaultUserAgent
            referer: "https://www.bruzz.be/"
            streams: [
                {
                    label: "BRUZZ TV Brussels Live (Rambla 720p HLS)"
                    url: "https://hls-origin01-bruzz.cdn02.rambla.be/main/adliveorigin-bruzz/_definst_/V3n5YY.smil/playlist.m3u8"
                },
                {
                    label: "BRUZZ Ice Live Studio Video (Jetstream Auto-Token HLS)"
                    url: "https://takeoff.jetstre.am/?account=fmbrussel&file=BruzzIceVideo&output=playlist.m3u8&protocol=https&service=wowza&type=live"
                }
            ]
        },
        {
            id: "bruzz_ice_brussels"
            title: "BRUZZ Ice (Live Studio Video)"
            region: "Brussels-Capital Region, BE"
            type: "dutch_tv"
            pageUrl: "https://www.bruzz.be/kijken"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_nl.png"
            description: "Secondary live video stream on BRUZZ (live DJ sets/music studio) — verified Jetstream HLS + MP3 audio fallback."
            userAgent: m.defaultUserAgent
            referer: "https://www.bruzz.be/"
            streams: [
                {
                    label: "BRUZZ Ice Live Studio Video (Jetstream Auto-Token HLS)"
                    url: "https://takeoff.jetstre.am/?account=fmbrussel&file=BruzzIceVideo&output=playlist.m3u8&protocol=https&service=wowza&type=live"
                },
                {
                    label: "BRUZZ Ice Live Studio Video Mirror 2 (XLCDN HLS)"
                    url: "https://rrr.sz.xlcdn.com/?account=fmbrussel&file=BruzzIceVideo&type=live&service=wowza&protocol=https&output=playlist.m3u8"
                },
                {
                    label: "BRUZZ Ice Live Radio Audio Only (MP3)"
                    url: "https://i2.cdn.jetstre.am:8000/sz=fmbrussel=BruzzIcemp3"
                    audio: true
                }
            ]
        },
        {
            id: "nl_national_extra"
            title: "NL Nationaal: SBS6 Classics & Dance Television"
            region: "Nederland (National & Music)"
            type: "dutch_tv"
            pageUrl: "https://www.kijk.nl/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_nl.png"
            description: "Verified national/thematic Dutch 1080p HLS feeds (SBS6 Classics & Dance Television)."
            userAgent: m.defaultUserAgent
            referer: "https://www.kijk.nl/"
            streams: [
                {
                    label: "SBS6 Classics HD (Talpa 1080p HLS)"
                    url: "https://sbs6classic.prd1.talpatvcdn.nl/v1/master/8ada1ed2ae3b9c3db6fc5e604cfa78fc7d2d745e/sbs6classic_ssai/fea54560ba684701a2143f33a9cf4489/index.m3u8"
                },
                {
                    label: "Dance Television Netherlands (1080p HLS)"
                    url: "https://m1b2.worldcast.tv/dancetelevisionone/2/dancetelevisionone.m3u8"
                }
            ]
        }
    ]

    ' =========================================================================
    ' SECTION 4: French TV (France 24, franceinfo, BFM, Euronews, TV5, LCP, Arte)
    ' =========================================================================
    m.frenchTvChannels = [
        {
            id: "france24_fr"
            title: "France 24 (Français)"
            region: "France (International News)"
            type: "french_tv"
            pageUrl: "https://www.france24.com/fr/direct"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_fr.png"
            description: "24/7 international French news broadcast from Paris; unblocked worldwide."
            userAgent: m.defaultUserAgent
            referer: "https://www.france24.com/"
            streams: [
                {
                    label: "France 24 Français Official Akamai HD (1080p HLS)"
                    url: "https://live.france24.com/hls/live/2037179-b/F24_FR_HI_HLS/master_5000.m3u8"
                }
            ]
        },
        {
            id: "franceinfo_fr"
            title: "franceinfo:"
            region: "France (Public Continuous News)"
            type: "french_tv"
            pageUrl: "https://www.francetvinfo.fr/en-direct/tv.html"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_fr.png"
            description: "French public continuous news channel (France Télévisions / Radio France)."
            userAgent: m.defaultUserAgent
            referer: "https://www.francetvinfo.fr/"
            streams: [
                {
                    label: "franceinfo: Live HD (720p HLS)"
                    url: "https://r.eu.cdn-redge.media/livehls/oeu/mt/live/france_info/live.livx/playlist.m3u8"
                }
            ]
        },
        {
            id: "bfm_tv_fr"
            title: "BFM TV & BFM2"
            region: "France (Rolling News)"
            type: "french_tv"
            pageUrl: "https://www.bfmtv.com/en-direct/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_fr.png"
            description: "Leading French rolling news network (BFM TV + BFM2 live feeds)."
            userAgent: m.defaultUserAgent
            referer: "https://www.bfmtv.com/"
            streams: [
                {
                    label: "BFM TV Live HD (Redge 1080p HLS)"
                    url: "https://n-5-2.eu.cdn-redge.media/livehls/oeu/mt/live/bfm_tv/live.livx/playlist.m3u8"
                },
                {
                    label: "BFM TV Official SFR CDN Mirror (HLS)"
                    url: "https://ncdn-live-bfm.pfd.sfr.net/shls/LIVE$BFM_TV/index.m3u8?end=END&start=LIVE"
                },
                {
                    label: "BFM2 Live HD (CloudFront 1080p HLS)"
                    url: "https://d1ib1gsg71oarf.cloudfront.net/v1/master/3722c60a815c199d9c0ef36c5b73da68a62b09d1/cc-scp7wda722jph/BFM2_FR.m3u8"
                }
            ]
        },
        {
            id: "euronews_fr"
            title: "Euronews Français"
            region: "Europe (French Language)"
            type: "french_tv"
            pageUrl: "https://fr.euronews.com/live"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_fr.png"
            description: "24/7 pan-European news broadcast in French."
            userAgent: m.defaultUserAgent
            referer: "https://fr.euronews.com/"
            streams: [
                {
                    label: "Euronews Français Live HD (Wurl 720p HLS)"
                    url: "https://2f6c5bf4.wurl.com/master/f36d25e7e52f1ba8d7e56eb859c636563214f541/UmxheHhUVi1ldV9FdXJvbmV3c0ZyYW5jYWlzX0hMUw/playlist.m3u8"
                }
            ]
        },
        {
            id: "tv5monde_fr"
            title: "TV5Monde (FBS / Europe)"
            region: "Francophonie (FR / BE / CH / MC)"
            type: "french_tv"
            pageUrl: "https://www.tv5monde.com/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_fr.png"
            description: "International Francophone public television network."
            userAgent: m.defaultUserAgent
            referer: "https://www.tv5monde.com/"
            streams: [
                {
                    label: "TV5Monde France-Belgique-Suisse-Monaco (720p HLS)"
                    url: "https://n-5-2.eu.cdn-redge.media/livehls/oeu/mt/live/tv5_monde_fbs/live.livx/playlist.m3u8"
                }
            ]
        },
        {
            id: "lcp_fr"
            title: "LCP — Assemblée Nationale"
            region: "France (Parliament & Public Affairs)"
            type: "french_tv"
            pageUrl: "https://lcp.fr/direct"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_fr.png"
            description: "French National Assembly public affairs & documentary channel."
            userAgent: m.defaultUserAgent
            referer: "https://lcp.fr/"
            streams: [
                {
                    label: "LCP Assemblée Nationale Live (720p HLS)"
                    url: "https://n-5-2.eu.cdn-redge.media/livehls/oeu/mt/live/lcp/live.livx/playlist.m3u8"
                }
            ]
        },
        {
            id: "arte_fr"
            title: "Arte (Français)"
            region: "France / Europe (Culture & Docs)"
            type: "french_tv"
            pageUrl: "https://www.arte.tv/fr/direct/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_fr.png"
            description: "Franco-German public culture & documentary network (some programs EU geo-restricted)."
            userAgent: m.defaultUserAgent
            referer: "https://www.arte.tv/"
            streams: [
                {
                    label: "Arte Français Akamai Live (EU / VPN)"
                    url: "https://artesimulcast.akamaized.net/hls/live/2031003/artelive_fr/index.m3u8"
                }
            ]
        },
        {
            id: "20minutes_tv_fr"
            title: "20 Minutes TV (Île-de-France)"
            region: "Paris / Île-de-France"
            type: "french_tv"
            pageUrl: "https://www.20minutestv.fr/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_fr.png"
            description: "Paris & Île-de-France local news and talk television."
            userAgent: m.defaultUserAgent
            referer: "https://www.20minutestv.fr/"
            streams: [
                {
                    label: "20 Minutes TV Live (Digiteka 1080p HLS)"
                    url: "https://live-20minutestv.digiteka.com/1961167769/index.m3u8"
                }
            ]
        },
        {
            id: "figaro_tv_paris"
            title: "Le Figaro TV Île-de-France (Paris)"
            region: "Paris / Île-de-France (TNT Ch. 34)"
            type: "french_tv"
            pageUrl: "https://video.lefigaro.fr/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_fr.png"
            description: "Paris & Île-de-France local news, culture, and talk channel (TNT 34)."
            userAgent: m.defaultUserAgent
            referer: "https://video.lefigaro.fr/"
            streams: [
                {
                    label: "Le Figaro TV Île-de-France Live (Freecaster 1080p HLS)"
                    url: "https://figarotv-live.freecaster.com/live/freecaster/figarotv.m3u8"
                }
            ]
        },
        {
            id: "paris_premiere_fr"
            title: "Paris Première"
            region: "Paris / France (Culture & Talk)"
            type: "french_tv"
            pageUrl: "https://www.6play.fr/paris-premiere"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_fr.png"
            description: "Parisian culture, theater, cinema, and talk television."
            userAgent: m.defaultUserAgent
            referer: "https://www.6play.fr/"
            streams: [
                {
                    label: "Paris Première Live HD (720p HLS)"
                    url: "https://r.eu.cdn-redge.media/livehls/oeu/mt/live/paris_premiere/live.livx/playlist.m3u8"
                }
            ]
        },
        {
            id: "fr_national_tf1_m6"
            title: "France National: TF1, France 3, M6 & W9"
            region: "France (National Generalist)"
            type: "french_tv"
            pageUrl: "https://www.tf1.fr/"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_fr.png"
            description: "Major national French channels (TF1, France 3, M6, W9) — use LEFT/RIGHT to pick channel or * to favorite an individual stream."
            userAgent: m.defaultUserAgent
            referer: "https://www.tf1.fr/"
            streams: [
                {
                    label: "TF1 Live HD (1080p HLS)"
                    url: "https://r.eu.cdn-redge.media/livehls/oeu/mt/live/tf1/live.livx/playlist.m3u8"
                },
                {
                    label: "France 3 Live HD (1080p HLS)"
                    url: "https://r.eu.cdn-redge.media/livehls/oeu/mt/live/france_3/live.livx/playlist.m3u8"
                },
                {
                    label: "M6 Live HD (1080p HLS)"
                    url: "https://n-5-2.eu.cdn-redge.media/livehls/oeu/mt/live/m6_fr/live.livx/playlist.m3u8"
                },
                {
                    label: "W9 Live HD (1080p HLS)"
                    url: "https://r.eu.cdn-redge.media/livehls/oeu/mt/live/w9_fr/live.livx/playlist.m3u8"
                }
            ]
        },
        {
            id: "cnews_rmc_fr"
            title: "CNews, RMC Découverte & RMC Story"
            region: "France (News & Documentaries)"
            type: "french_tv"
            pageUrl: "https://www.cnews.fr/le-direct"
            rutubeId: ""
            playerIframeUrl: ""
            resolveFirst: false
            poster: "pkg:/images/channel_fr.png"
            description: "French rolling news (CNews) and factual/documentary channels (RMC Découverte & RMC Story)."
            userAgent: m.defaultUserAgent
            referer: "https://www.cnews.fr/"
            streams: [
                {
                    label: "CNews Live HD (1080p HLS)"
                    url: "https://raw.githubusercontent.com/Paradise-91/ParaTV/main/streams/canalplus/cnews-dm.m3u8"
                },
                {
                    label: "RMC Découverte HD (CloudFront 1080p HLS)"
                    url: "https://d16zzycxcd0m0r.cloudfront.net/v1/master/3722c60a815c199d9c0ef36c5b73da68a62b09d1/cc-hixvx5kymecr9/RMC_Decouverte_FR.m3u8"
                },
                {
                    label: "RMC Story HD (CloudFront 1080p HLS)"
                    url: "https://d15aro46bnpfm8.cloudfront.net/v1/master/3722c60a815c199d9c0ef36c5b73da68a62b09d1/cc-fqkqiax1078up/RMC_Story_FR.m3u8"
                }
            ]
        }
    ]
end sub

function findChannelById(channelId as String) as Object
    for each ch in m.tvChannels
        if ch.id = channelId then return ch
    end for
    for each cam in m.webcams
        if cam.id = channelId then return cam
    end for
    for each nlCh in m.dutchTvChannels
        if nlCh.id = channelId then return nlCh
    end for
    for each frCh in m.frenchTvChannels
        if frCh.id = channelId then return frCh
    end for
    return invalid
end function

sub rebuildFavorites()
    favKeys = GetFavoriteKeys()
    m.favorites = []
    for each fKey in favKeys
        parsed = ParseFavoriteKey(fKey)
        ch = findChannelById(parsed.channelId)
        if ch <> invalid and ch.streams <> invalid and parsed.streamIndex >= 0 and parsed.streamIndex < ch.streams.Count()
            sObj = ch.streams[parsed.streamIndex]
            m.favorites.Push({
                id: ch.id
                favKey: fKey
                favStreamIndex: parsed.streamIndex
                title: sObj.label + " (" + ch.title + ")"
                type: ch.type
                region: ch.region
                resolution: ch.resolution
                pageUrl: ch.pageUrl
                rutubeId: ch.rutubeId
                playerIframeUrl: ch.playerIframeUrl
                resolveFirst: false
                poster: ch.poster
                description: "Favorited stream from " + ch.title + ". " + ch.description
                userAgent: ch.userAgent
                referer: ch.referer
                streams: [sObj]
            })
        end if
    end for
    if m.tabLabels <> invalid and m.tabLabels.Count() > 0
        m.tabLabels[0].text = "★ FAVORITES (" + m.favorites.Count().ToStr() + ")"
    end if
end sub

function getActiveItems() as Object
    if m.activeSection = "fav" then return m.favorites
    if m.activeSection = "tv" then return m.tvChannels
    if m.activeSection = "webcam" then return m.webcams
    if m.activeSection = "dutch_tv" then return m.dutchTvChannels
    if m.activeSection = "french_tv" then return m.frenchTvChannels
    return m.tvChannels
end function

sub updateTabBar()
    tabOrder = ["fav", "tv", "webcam", "dutch_tv", "french_tv"]
    tabColors = ["0xCA8A04FF", "0x0284C7FF", "0x0D9488FF", "0xEA580CFF", "0x2563EBFF"]
    sectionTitles = [
        "★ FAVORITED STREAMS (" + m.favorites.Count().ToStr() + " saved — Press * to remove)",
        "1. REGIONAL TV CHANNELS (Nizhny Novgorod)",
        "2. NIZHNY NOVGOROD WEBCAMS (Novinki, Bor, Bridge, City)",
        "3. DUTCH & BELGIAN TV / RADIO (BVN, NL, Flanders, Brussels)",
        "4. FRENCH TV (France 24, franceinfo, BFM, Euronews, TV5, LCP)"
    ]

    for i = 0 to tabOrder.Count() - 1
        isAct = (tabOrder[i] = m.activeSection)
        if isAct
            m.tabBgs[i].color = tabColors[i]
            m.tabLabels[i].color = "0xFFFFFFFF"
            m.tabLines[i].visible = true
            m.activeSectionBar.color = tabColors[i]
            m.activeSectionLabel.text = sectionTitles[i]
        else
            m.tabBgs[i].color = "0x1E293BFF"
            m.tabLabels[i].color = "0x94A3B8FF"
            m.tabLines[i].visible = false
        end if
    end for
end sub

sub populateLists()
    favKeys = GetFavoriteKeys()
    favLookup = {}
    for each k in favKeys
        favLookup[k] = true
    end for

    items = getActiveItems()
    listContent = CreateObject("roSGNode", "ContentNode")
    if items.Count() = 0
        placeholder = listContent.CreateChild("ContentNode")
        placeholder.title = "(No favorited streams yet — pick a stream with ←/→ & press *)"
    else
        for each ch in items
            node = listContent.CreateChild("ContentNode")
            prefix = ""
            if m.activeSection = "fav"
                prefix = "★ "
            else if ch.streams <> invalid
                for sIdx = 0 to ch.streams.Count() - 1
                    if favLookup.DoesExist(MakeFavoriteKey(ch.id, sIdx))
                        prefix = "★ "
                        exit for
                    end if
                end for
            end if
            node.title = prefix + ch.title
        end for
    end if
    m.channelList.content = listContent
end sub

sub runFeedLoaderTask()
    m.tierStatusLabel.text = "Resolver: Syncing feeds..."
    m.feedTask = CreateObject("roSGNode", "FeedLoaderTask")
    m.feedTask.localServerUrl = m.localServerUrl
    m.feedTask.fallbackM3uUrl = m.fallbackM3uUrl
    m.feedTask.filterKeywords = m.filterKeywords
    m.feedTask.dutchM3uUrl = m.dutchM3uUrl
    m.feedTask.dutchKeywords = m.dutchKeywords
    m.feedTask.observeField("feedData", "onFeedsLoaded")
    m.feedTask.control = "run"
end sub

sub onFeedsLoaded()
    if m.feedTask = invalid then return
    m.tierStatusLabel.text = m.feedTask.feedSource
    data = m.feedTask.feedData
    if data = invalid then return

    ' Case 1: Tier A Local LAN Server returned full normalized channels.json
    if data.tv_channels <> invalid and data.tv_channels.Count() > 0
        newTv = []
        for each ch in data.tv_channels
            newTv.Push({
                id: ch.id
                title: ch.name
                type: "tv"
                pageUrl: ch.web_source_url
                rutubeId: ""
                playerIframeUrl: ""
                resolveFirst: false
                poster: ch.poster
                description: ch.notes
                userAgent: m.defaultUserAgent
                referer: ch.web_source_url
                streams: ch.streams
            })
        end for
        m.tvChannels = newTv
    end if

    if data.webcams <> invalid and data.webcams.Count() > 0
        newCams = []
        for each cam in data.webcams
            newCams.Push({
                id: cam.id
                title: cam.name
                type: "webcam"
                resolution: cam.resolution
                pageUrl: cam.web_source_url
                rutubeId: ""
                playerIframeUrl: ""
                resolveFirst: false
                poster: cam.poster
                description: cam.notes
                userAgent: m.defaultUserAgent
                referer: m.defaultReferer
                streams: cam.streams
            })
        end for
        m.webcams = newCams
    end if

    if data.dutch_tv_channels <> invalid and data.dutch_tv_channels.Count() > 0
        newNl = []
        for each nlCh in data.dutch_tv_channels
            chType = "dutch_tv"
            if nlCh.type <> invalid and nlCh.type <> "" then chType = nlCh.type
            newNl.Push({
                id: nlCh.id
                title: nlCh.name
                region: nlCh.region
                type: chType
                pageUrl: nlCh.web_source_url
                rutubeId: ""
                playerIframeUrl: ""
                resolveFirst: false
                poster: nlCh.poster
                description: nlCh.notes
                userAgent: m.defaultUserAgent
                referer: nlCh.web_source_url
                streams: nlCh.streams
            })
        end for
        m.dutchTvChannels = newNl
    end if

    if data.french_tv_channels <> invalid and data.french_tv_channels.Count() > 0
        newFr = []
        for each frCh in data.french_tv_channels
            newFr.Push({
                id: frCh.id
                title: frCh.name
                region: frCh.region
                type: "french_tv"
                pageUrl: frCh.web_source_url
                rutubeId: ""
                playerIframeUrl: ""
                resolveFirst: false
                poster: frCh.poster
                description: frCh.notes
                userAgent: m.defaultUserAgent
                referer: frCh.web_source_url
                streams: frCh.streams
            })
        end for
        m.frenchTvChannels = newFr
    end if

    ' Case 2: Tier B On-Device M3U Parser discovered streams from ru.m3u or nl.m3u
    if data.discovered_m3u <> invalid and data.discovered_m3u.Count() > 0
        for each entry in data.discovered_m3u
            tLower = LCase(entry.title)
            for each ch in m.tvChannels
                if (Instr(1, tLower, "ннтв") > 0 and ch.id = "nntv") or (Instr(1, tLower, "волга 24") > 0 and ch.id = "volga_24") or (Instr(1, tLower, "волга") > 0 and Instr(1, tLower, "24") = 0 and ch.id = "volga_tv")
                    exists = false
                    for each s in ch.streams
                        if s.url = entry.url then exists = true
                    end for
                    if not exists
                        ch.streams.Push({
                            label: "M3U Aggregator: " + entry.title
                            url: entry.url
                        })
                    end if
                end if
            end for
        end for
    end if

    if data.discovered_dutch_m3u <> invalid and data.discovered_dutch_m3u.Count() > 0
        for each entry in data.discovered_dutch_m3u
            tLower = LCase(entry.title)
            for each nlCh in m.dutchTvChannels
                matched = false
                if Instr(1, tLower, "bvn") > 0 and nlCh.id = "bvn_live" then matched = true
                if Instr(1, tLower, "at5") > 0 and nlCh.id = "at5_amsterdam" then matched = true
                if (Instr(1, tLower, "nh (") > 0 or Instr(1, tLower, "nh nieuws") > 0) and nlCh.id = "nh_nieuws" then matched = true
                if Instr(1, tLower, "rijnmond") > 0 and nlCh.id = "rtv_rijnmond" then matched = true
                if Instr(1, tLower, "omroep west") > 0 and nlCh.id = "omroep_west" then matched = true
                if Instr(1, tLower, "omroep brabant") > 0 and nlCh.id = "omroep_brabant" then matched = true
                if Instr(1, tLower, "rtv utrecht") > 0 and nlCh.id = "rtv_utrecht" then matched = true
                if Instr(1, tLower, "gelderland") > 0 and nlCh.id = "omroep_gelderland" then matched = true
                if (Instr(1, tLower, "trends z") > 0 or Instr(1, tLower, "kanaal z") > 0) and nlCh.id = "trends_z_kanaal_z" then matched = true
                if Instr(1, tLower, "bruzz ice") > 0 and nlCh.id = "bruzz_ice_brussels" then matched = true
                if Instr(1, tLower, "bruzz") > 0 and Instr(1, tLower, "ice") = 0 and nlCh.id = "bruzz_tv_brussels" then matched = true

                if matched
                    exists = false
                    for each s in nlCh.streams
                        if s.url = entry.url then exists = true
                    end for
                    if not exists
                        nlCh.streams.Push({
                            label: "iptv-org NL: " + entry.title
                            url: entry.url
                        })
                    end if
                end if
            end for
        end for
    end if

    rebuildFavorites()
    focusSection(m.activeSection)
end sub

sub focusSection(section as String)
    m.activeSection = section
    m.preselectedStreamIndex = 0
    updateTabBar()
    populateLists()
    m.channelList.setFocus(true)

    items = getActiveItems()
    if items.Count() > 0
        idx = m.channelList.itemFocused
        if idx < 0 or idx >= items.Count() then idx = 0
        m.currentItem = items[idx]
        updateDetailsPanel(m.currentItem)
    else
        m.currentItem = invalid
        m.detailBadge.text = "★ FAVORITES"
        m.detailBadge.color = "0xFACC15FF"
        m.detailTitle.text = "No favorited streams yet"
        m.detailPageUrl.text = ""
        m.detailStatus.text = "Switch tabs (<< / >>), pick a stream (←/→), & press *"
        m.detailDescription.text = "You can favorite individual streams or cameras inside any multi-stream channel group."
        m.streamPreviewList.text = ""
    end if
end sub

sub cycleSection(delta as Integer)
    sections = ["fav", "tv", "webcam", "dutch_tv", "french_tv"]
    curIdx = 0
    for i = 0 to sections.Count() - 1
        if sections[i] = m.activeSection
            curIdx = i
            exit for
        end if
    end for
    nextIdx = (curIdx + delta + sections.Count()) mod sections.Count()
    focusSection(sections[nextIdx])
end sub

sub cyclePreselectedStream(delta as Integer)
    if m.currentItem = invalid or m.currentItem.streams = invalid then return
    count = m.currentItem.streams.Count()
    if count <= 1 then return
    m.preselectedStreamIndex = (m.preselectedStreamIndex + delta + count) mod count
    updateDetailsPanel(m.currentItem)
end sub

sub onChannelFocused()
    items = getActiveItems()
    idx = m.channelList.itemFocused
    if idx >= 0 and idx < items.Count()
        m.currentItem = items[idx]
        m.preselectedStreamIndex = 0
        updateDetailsPanel(m.currentItem)
    end if
end sub

sub onChannelSelected()
    items = getActiveItems()
    idx = m.channelList.itemSelected
    if idx >= 0 and idx < items.Count()
        launchFeedItem(items[idx])
    end if
end sub

sub updateDetailsPanel(item as Object)
    if item = invalid then return
    m.detailTitle.text = item.title
    m.detailPageUrl.text = "Source: " + item.pageUrl
    m.detailDescription.text = item.description
    m.channelPoster.uri = item.poster

    if item.type = "webcam"
        res = "1080p"
        if item.resolution <> invalid and item.resolution <> "" then res = item.resolution
        m.detailBadge.text = "NIZHNY NOVGOROD WEBCAM (" + res + ")"
        m.detailBadge.color = "0x2DD4BFFF"
    else if item.type = "dutch_tv"
        reg = "Nederland & Vlaanderen"
        if item.region <> invalid and item.region <> "" then reg = item.region
        m.detailBadge.text = "DUTCH & FLEMISH TV • " + UCase(reg)
        m.detailBadge.color = "0xFB923CFF"
    else if item.type = "french_tv"
        reg = "France"
        if item.region <> invalid and item.region <> "" then reg = item.region
        m.detailBadge.text = "FRENCH TV • " + UCase(reg)
        m.detailBadge.color = "0x60A5FAFF"
    else if item.type = "radio"
        reg = "West-Vlaanderen & Leuven"
        if item.region <> invalid and item.region <> "" then reg = item.region
        m.detailBadge.text = "LIVE RADIO (AUDIO) • " + UCase(reg)
        m.detailBadge.color = "0x34D399FF"
    else
        m.detailBadge.text = "REGIONAL TV BROADCAST"
        m.detailBadge.color = "0x38BDF8FF"
    end if

    if m.preselectedStreamIndex >= item.streams.Count()
        m.preselectedStreamIndex = 0
    end if

    favKeys = GetFavoriteKeys()
    favLookup = {}
    for each k in favKeys
        favLookup[k] = true
    end for

    streamLines = []
    maxLines = 7
    for i = 0 to item.streams.Count() - 1
        if i < maxLines
            prefix = "   "
            if i = m.preselectedStreamIndex
                prefix = "► "
            end if
            fKey = MakeFavoriteKey(item.id, i)
            if m.activeSection = "fav" and item.favKey <> invalid then fKey = item.favKey
            star = ""
            if favLookup.DoesExist(fKey) then star = "★ "
            streamLines.Push(prefix + star + "[" + (i + 1).ToStr() + "] " + item.streams[i].label)
        end if
    end for
    if item.streams.Count() > maxLines
        streamLines.Push("   ... +" + (item.streams.Count() - maxLines).ToStr() + " more feeds")
    end if
    m.streamPreviewList.text = streamLines.Join(Chr(10))

    curKey = MakeFavoriteKey(item.id, m.preselectedStreamIndex)
    if m.activeSection = "fav" and item.favKey <> invalid then curKey = item.favKey
    if favLookup.DoesExist(curKey)
        m.detailStatus.text = "★ FAVORITED STREAM [" + (m.preselectedStreamIndex + 1).ToStr() + "/" + item.streams.Count().ToStr() + "] — OK: Watch • *: Unfav"
    else
        m.detailStatus.text = "Feed [" + (m.preselectedStreamIndex + 1).ToStr() + "/" + item.streams.Count().ToStr() + "] — OK: Watch • ←/→: Stream • *: Fav"
    end if
end sub

sub onTvSelected()
    idx = m.tvList.itemSelected
    if idx >= 0 and idx < m.tvChannels.Count()
        launchFeedItem(m.tvChannels[idx])
    end if
end sub

sub onWebcamSelected()
    idx = m.webcamList.itemSelected
    if idx >= 0 and idx < m.webcams.Count()
        launchFeedItem(m.webcams[idx])
    end if
end sub

sub onUsWebcamSelected()
    idx = m.usWebcamList.itemSelected
    if idx >= 0 and idx < m.usWebcams.Count()
        launchFeedItem(m.usWebcams[idx])
    end if
end sub

sub onDutchTvSelected()
    idx = m.dutchTvList.itemSelected
    if idx >= 0 and idx < m.dutchTvChannels.Count()
        launchFeedItem(m.dutchTvChannels[idx])
    end if
end sub

sub launchFeedItem(item as Object)
    m.lastFocusedIndex = m.channelList.itemFocused
    m.savedGlobalCaptionMode = m.videoPlayer.globalCaptionMode
    m.captionTrackIndex = -1
    m.currentItem = item
    m.activeStreamList = []
    for each s in item.streams
        m.activeStreamList.Push(s)
    end for

    m.currentStreamIndex = m.preselectedStreamIndex
    if m.currentStreamIndex < 0 or m.currentStreamIndex >= m.activeStreamList.Count()
        m.currentStreamIndex = 0
    end if

    if item.resolveFirst = true and item.rutubeId <> "" and m.preselectedStreamIndex = 0
        m.waitingForInitialResolve = true
        m.detailStatus.text = "Fetching fresh live stream token..."
        runStreamResolver(item)
    else
        m.waitingForInitialResolve = false
        m.detailStatus.text = "Starting live stream..."
        startPlayback(item, m.activeStreamList[m.currentStreamIndex])
        if item.pageUrl <> ""
            runStreamResolver(item)
        end if
    end if
end sub

sub runStreamResolver(item as Object)
    m.resolverTask = CreateObject("roSGNode", "StreamResolverTask")
    m.resolverTask.channelId = item.id
    m.resolverTask.pageUrl = item.pageUrl
    if item.rutubeId <> invalid then m.resolverTask.rutubeId = item.rutubeId
    if item.playerIframeUrl <> invalid then m.resolverTask.playerIframeUrl = item.playerIframeUrl

    fallbacks = []
    for each s in item.streams
        fallbacks.Push(s.url)
    end for
    m.resolverTask.fallbackUrls = fallbacks
    m.resolverTask.observeField("resolvedUrl", "onStreamResolved")
    m.resolverTask.control = "run"
end sub

sub onStreamResolved()
    if m.resolverTask = invalid then return
    url = m.resolverTask.resolvedUrl
    sourceLabel = m.resolverTask.resolvedSource
    item = m.currentItem

    if url <> ""
        existingIndex = -1
        for i = 0 to m.activeStreamList.Count() - 1
            if m.activeStreamList[i].url = url
                existingIndex = i
                exit for
            end if
        end for

        if existingIndex = -1
            if m.waitingForInitialResolve
                newList = [{
                    label: sourceLabel
                    url: url
                }]
                for each s in m.activeStreamList
                    newList.Push(s)
                end for
                m.activeStreamList = newList
                m.currentStreamIndex = 0
            else
                m.activeStreamList.Push({
                    label: sourceLabel
                    url: url
                })
                if m.videoPlayer.visible = true and m.videoPlayer.state = "error"
                    m.currentStreamIndex = m.activeStreamList.Count() - 1
                    startPlayback(item, m.activeStreamList[m.currentStreamIndex])
                end if
            end if
        end if
    end if

    if m.waitingForInitialResolve
        m.waitingForInitialResolve = false
        if m.activeStreamList.Count() > 0
            startPlayback(item, m.activeStreamList[m.currentStreamIndex])
        else
            m.detailStatus.text = "Error: Could not resolve stream URL"
        end if
    end if
end sub

sub startPlayback(item as Object, streamObj as Object)
    isAudioOnly = (item.type = "radio" or streamObj.audio = true or Right(LCase(streamObj.url), 4) = ".mp3")

    if isAudioOnly
        m.videoPlayer.control = "stop"
        m.videoPlayer.visible = false

        audioContent = CreateObject("roSGNode", "ContentNode")
        audioContent.url = streamObj.url
        audioContent.title = item.title
        audioContent.streamFormat = "mp3"
        audioContent.HttpSendClientCertificates = true
        audioContent.HttpCertificatesFile = "common:/certs/ca-bundle.crt"

        m.menuGroup.visible = false
        m.radioOverlay.visible = true
        m.radioTitle.text = streamObj.label
        m.radioSubtitle.text = "Station [" + (m.currentStreamIndex + 1).ToStr() + "/" + m.activeStreamList.Count().ToStr() + "] — Connecting to live radio..."
        m.audioPlayer.content = audioContent
        m.audioPlayer.control = "play"
        m.top.setFocus(true)
        return
    end if

    m.audioPlayer.control = "stop"
    m.radioOverlay.visible = false

    videoContent = CreateObject("roSGNode", "ContentNode")
    videoContent.url = streamObj.url
    videoContent.title = item.title

    if Right(LCase(streamObj.url), 4) = ".mp4"
        videoContent.streamFormat = "mp4"
        videoContent.live = false
    else
        videoContent.streamFormat = "hls"
        videoContent.live = true
    end if

    videoContent.HttpSendClientCertificates = true
    videoContent.HttpCertificatesFile = "common:/certs/ca-bundle.crt"

    ua = m.defaultUserAgent
    if item.userAgent <> invalid and item.userAgent <> "" then ua = item.userAgent
    ref = m.defaultReferer
    if item.referer <> invalid and item.referer <> "" then ref = item.referer

    videoContent.HttpHeaders = [
        "User-Agent: " + ua,
        "Referer: " + ref
    ]

    m.menuGroup.visible = false
    m.videoPlayer.visible = true
    m.videoPlayer.content = videoContent
    m.videoPlayer.control = "play"
    m.videoPlayer.setFocus(true)

    showOsd(item.title, "Feed [" + (m.currentStreamIndex + 1).ToStr() + "/" + m.activeStreamList.Count().ToStr() + "]: " + streamObj.label + "  (Press LEFT/RIGHT to switch camera/mirror)")
end sub

sub onAudioStateChanged()
    state = m.audioPlayer.state
    streamObj = m.activeStreamList[m.currentStreamIndex]
    if state = "playing"
        m.radioSubtitle.text = "LIVE AUDIO PLAYING  [" + (m.currentStreamIndex + 1).ToStr() + "/" + m.activeStreamList.Count().ToStr() + "] — " + streamObj.url
    else if state = "buffering"
        m.radioSubtitle.text = "Buffering live radio stream..."
    else if state = "error"
        m.radioSubtitle.text = "Audio Stream Error — Press LEFT/RIGHT to try another station or BACK to return"
    end if
end sub

sub switchStream(delta as Integer)
    if m.activeStreamList.Count() <= 1
        showOsd(m.currentItem.title, "Only 1 stream source available for this item")
        return
    end if

    count = m.activeStreamList.Count()
    m.currentStreamIndex = (m.currentStreamIndex + delta + count) mod count
    m.preselectedStreamIndex = m.currentStreamIndex
    m.videoPlayer.control = "stop"
    startPlayback(m.currentItem, m.activeStreamList[m.currentStreamIndex])
end sub

sub onVideoStateChanged()
    state = m.videoPlayer.state
    item = m.currentItem

    if state = "error"
        if m.currentStreamIndex + 1 < m.activeStreamList.Count()
            m.currentStreamIndex = m.currentStreamIndex + 1
            nextStream = m.activeStreamList[m.currentStreamIndex]
            showOsd(item.title, "Stream error. Switching to next feed: " + nextStream.label)
            startPlayback(item, nextStream)
        else
            showOsd(item.title, "Stream Error (" + m.videoPlayer.errorCode.ToStr() + "): " + m.videoPlayer.errorMsg + " — Press BACK to return")
        end if
    else if state = "playing"
        streamObj = m.activeStreamList[m.currentStreamIndex]
        ccHint = ""
        if m.videoPlayer.availableSubtitleTracks <> invalid and m.videoPlayer.availableSubtitleTracks.Count() > 0
            ccHint = "  •  CC Available (Press UP)"
        end if
        showOsd("LIVE: " + item.title, "Feed [" + (m.currentStreamIndex + 1).ToStr() + "/" + m.activeStreamList.Count().ToStr() + "]: " + streamObj.label + ccHint)
    end if
end sub

sub toggleInAppCaptions()
    tracks = m.videoPlayer.availableSubtitleTracks
    if tracks = invalid or tracks.Count() = 0
        showOsd(m.currentItem.title, "No closed captions / subtitles available on this stream")
        return
    end if

    m.captionTrackIndex = m.captionTrackIndex + 1
    if m.captionTrackIndex >= tracks.Count()
        m.captionTrackIndex = -1
    end if

    if m.captionTrackIndex >= 0
        track = tracks[m.captionTrackIndex]
        m.videoPlayer.globalCaptionMode = "On"
        m.videoPlayer.subtitleTrack = track.TrackName
        trackLabel = track.TrackName
        if track.Description <> invalid and track.Description <> ""
            trackLabel = track.Description
        else if track.Language <> invalid and track.Language <> ""
            trackLabel = UCase(track.Language)
        end if
        showOsd("CAPTIONS: ON", trackLabel + "  [" + (m.captionTrackIndex + 1).ToStr() + "/" + tracks.Count().ToStr() + "]  (Press UP to cycle / turn OFF)")
    else
        m.videoPlayer.globalCaptionMode = "Off"
        m.videoPlayer.subtitleTrack = ""
        showOsd("CAPTIONS: OFF", "Closed captions turned off  (Press UP to turn ON)")
    end if
end sub

sub showOsd(titleText as String, subText as String)
    m.osdTitle.text = titleText
    m.osdSubtitle.text = subText
    m.osdBanner.visible = true
    m.osdTimer.control = "stop"
    m.osdTimer.control = "start"
end sub

sub onOsdTimerFired()
    m.osdBanner.visible = false
end sub

sub stopPlaybackAndReturn()
    m.videoPlayer.control = "stop"
    m.videoPlayer.visible = false
    if m.savedGlobalCaptionMode <> invalid and m.savedGlobalCaptionMode <> ""
        m.videoPlayer.globalCaptionMode = m.savedGlobalCaptionMode
    end if
    m.captionTrackIndex = -1
    m.audioPlayer.control = "stop"
    m.radioOverlay.visible = false
    m.osdBanner.visible = false
    m.menuGroup.visible = true
    m.channelList.setFocus(true)

    items = getActiveItems()
    if m.lastFocusedIndex <> invalid and m.lastFocusedIndex >= 0 and m.lastFocusedIndex < items.Count()
        m.channelList.jumpToItem = m.lastFocusedIndex
        m.currentItem = items[m.lastFocusedIndex]
    end if
    if m.currentItem <> invalid and m.currentItem.streams <> invalid and m.currentStreamIndex >= 0 and m.currentStreamIndex < m.currentItem.streams.Count()
        m.preselectedStreamIndex = m.currentStreamIndex
    end if
    updateDetailsPanel(m.currentItem)
end sub

function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false

    ' 1. Fullscreen Video or Audio Radio Player Key Controls
    if m.videoPlayer.visible or m.radioOverlay.visible
        if key = "back"
            stopPlaybackAndReturn()
            return true
        else if key = "right" or key = "fastforward"
            switchStream(1)
            return true
        else if key = "left" or key = "rewind"
            switchStream(-1)
            return true
        else if key = "up" and m.videoPlayer.visible
            toggleInAppCaptions()
            return true
        else if key = "OK" or key = "info"
            if m.videoPlayer.visible
                streamObj = m.activeStreamList[m.currentStreamIndex]
                showOsd("LIVE: " + m.currentItem.title, "Feed [" + (m.currentStreamIndex + 1).ToStr() + "/" + m.activeStreamList.Count().ToStr() + "]: " + streamObj.label + " (LEFT/RIGHT to switch)")
            end if
            return true
        end if
        return false
    end if

    ' 2. Menu Key Controls across all 4 sections
    if key = "fastforward"
        cycleSection(1)
        return true
    else if key = "rewind"
        cycleSection(-1)
        return true
    else if key = "right"
        cyclePreselectedStream(1)
        return true
    else if key = "left"
        cyclePreselectedStream(-1)
        return true
    else if key = "play"
        launchFeedItem(m.currentItem)
        return true
    else if key = "down"
        items = getActiveItems()
        if items.Count() = 0 or m.channelList.itemFocused >= items.Count() - 1
            cycleSection(1)
            return true
        end if
    else if key = "up"
        items = getActiveItems()
        if items.Count() = 0 or m.channelList.itemFocused <= 0
            cycleSection(-1)
            return true
        end if
    else if key = "options"
        ' Toggle Favorite on the CURRENTLY SELECTED STREAM (menu only — Roku intercepts * during fullscreen video)
        if m.currentItem <> invalid and m.currentItem.id <> invalid and m.currentItem.id <> ""
            savedSection = m.activeSection
            savedIdx = m.channelList.itemFocused
            savedStreamIdx = m.preselectedStreamIndex

            if savedSection = "fav" and m.currentItem.favKey <> invalid
                favKey = m.currentItem.favKey
            else
                favKey = MakeFavoriteKey(m.currentItem.id, savedStreamIdx)
            end if

            isNowFav = ToggleFavoriteKey(favKey)
            rebuildFavorites()
            populateLists()

            items = getActiveItems()
            if savedSection = "fav" and items.Count() = 0
                focusSection("fav")
            else
                if savedIdx >= items.Count() then savedIdx = items.Count() - 1
                if savedIdx < 0 then savedIdx = 0
                m.channelList.jumpToItem = savedIdx
                m.currentItem = items[savedIdx]
                if savedSection <> "fav" then m.preselectedStreamIndex = savedStreamIdx
                updateDetailsPanel(m.currentItem)
            end if

            if isNowFav
                m.detailStatus.text = "★ Favorited this stream! (Saved to Roku)"
            else
                m.detailStatus.text = "Removed stream from Favorites"
            end if
            return true
        end if
    else if key = "replay"
        runFeedLoaderTask()
        return true
    end if

    return false
end function
