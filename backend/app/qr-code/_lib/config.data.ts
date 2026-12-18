/* ============================================================
   Park seed-data factory.
   Location-specific content based on official wonderla.com
   for all 5 Wonderla parks: Bengaluru, Kochi, Hyderabad,
   Bhubaneswar, and Chennai — including GPS-ready parkMap
   coordinates, walking directions, signature rides, dining
   menus, official timings, and safety guidelines.
   Everything remains 100% editable per park in Admin CMS.
============================================================ */

import type {
  DiningOutlet,
  EventItem,
  GuidelineItem,
  LandingIcons,
  MaintenanceItem,
  MediaItem,
  ParkConfig,
  ParkMapPlace,
  ParkMapZone,
  SafetyItem,
  WaitTimeItem,
  WaveRainItem,
} from "./types";

/* Default landing-tile icons (used as fallback + seed). */
export const DEFAULT_LANDING_ICONS: LandingIcons = {
  parkMap: "🗺️",
  ridesEvents: "🎠",
  dining: "🍴",
  waitTimes: "🕐",
  guidelines: "📏",
  wavePool: "🌊",
  safety: "🛡️",
  maintenance: "🔧",
};

const slugify = (s: string) =>
  s.toLowerCase().trim().replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "");

/* Per-city hero image (used as each park's map image by default). */
const PARK_HERO: Record<string, string> = {
  bengaluru: "/wonderla/parks/bengaluru-layout.jpg",
  kochi: "/wonderla/parks/kochi-layout.jpg",
  hyderabad: "/wonderla/parks/hyderabad-layout.jpg",
  bhubaneswar: "/wonderla/parks/bhubaneswar.png",
  chennai: "/wonderla/parks/chennai-layout.jpg",
};

/* Keep the original city artwork on the landing screen. */
export const PARK_LANDING_HERO: Record<string, string> = {
  bengaluru: "/wonderla/parks/bengaluru.png",
  kochi: "/wonderla/parks/kochi.png",
  hyderabad: "/wonderla/parks/hyderabad.png",
  bhubaneswar: "/wonderla/parks/bhubaneswar.png",
  chennai: "/wonderla/parks/chennai.png",
};

/* Official park center GPS coordinates. */
export const PARK_COORDINATES: Record<string, { lat: number; lng: number }> = {
  bengaluru: { lat: 12.8345, lng: 77.3999 },
  kochi: { lat: 10.0263, lng: 76.3930 },
  hyderabad: { lat: 17.2169, lng: 78.5297 },
  bhubaneswar: { lat: 20.2082, lng: 85.6441 },
  chennai: { lat: 12.7426, lng: 80.1738 },
};

/* Helper: derive realistic in-park GPS coordinates from park center + (x, y) layout. */
function makePlace(
  slug: string,
  name: string,
  category: string,
  x: number,
  y: number,
  directions: string,
  exactCoords?: { lat: number; lng: number }
): ParkMapPlace {
  const center = PARK_COORDINATES[slug] || PARK_COORDINATES.bengaluru;
  const lat =
    exactCoords?.lat ??
    Number((center.lat + ((50 - y) / 50) * 0.0018).toFixed(6));
  const lng =
    exactCoords?.lng ??
    Number((center.lng + ((x - 50) / 50) * 0.0021).toFixed(6));
  return { name, category, x, y, lat, lng, directions };
}

/* Shared official Wonderla safety & guidelines templates. */
const SHARED_SAFETY_HYGIENE: SafetyItem[] = [
  {
    img: "",
    title: "Advanced Safety Technology",
    description:
      "Every Wonderla ride is engineered with international safety redundancies and daily computer-assisted checks.",
  },
  {
    img: "",
    title: "Daily Technical Inspections",
    description:
      "Certified ride engineers perform multi-point mechanical, electrical, and harness inspections before park opening.",
  },
  {
    img: "",
    title: "24x7 First Aid & Emergency Crew",
    description:
      "Dedicated medical bays, lifeguards at every water attraction, and trained emergency response teams on duty all day.",
  },
  {
    img: "",
    title: "Water Quality & Filtration",
    description:
      "Pools use continuous reverse-osmosis and automated chlorination tested hourly (chlorine 1-3 ppm, pH 7.2-7.8).",
  },
  {
    img: "",
    title: "Park-Wide Sanitization",
    description:
      "Restrooms, locker bays, ride queues, and dining halls are sanitized at regular intervals throughout park hours.",
  },
];

const SHARED_GUIDELINES: GuidelineItem[] = [
  {
    title: "Park Timings",
    description:
      "Weekdays: 11:00 AM – 6:00 PM (Water rides open 12:30 PM – 5:00 PM). Weekends & Holidays: 11:00 AM – 7:00 PM (Water rides open 12:00 PM – 6:00 PM).",
  },
  {
    title: "Height & Ticket Categories",
    description:
      "Regular ticket for guests above 140 cm; Child ticket for 85–140 cm; Free entry for little ones below 85 cm.",
    minHeight: "140 cm",
  },
  {
    title: "Swimwear Dress Code (Water Rides)",
    description:
      "100% nylon or lycra swimwear is mandatory for all water rides and pools. Denim, cotton, sarees, and loose accessories are not permitted in water zones.",
  },
  {
    title: "Lockers, Changing Rooms & Cashless EZ Pay",
    description:
      "Digital lockers, showers, and changing rooms are located next to the Water Zone. Load your EZ Pay wristband for tap-and-go dining and locker rentals.",
  },
  {
    title: "Health & Safety Advisory",
    description:
      "High-thrill coasters and drop towers are not recommended for expectant mothers or guests with heart, neck, or back conditions. Follow ride operator cues at all times.",
  },
];

const SHARED_WAVE_RAIN: WaveRainItem[] = [
  {
    img: "",
    title: "Wave Pool",
    timeSlot: ["12:30 PM", "01:30 PM", "02:30 PM", "03:30 PM", "04:30 PM"],
    rideDuration: 20,
  },
  {
    img: "",
    title: "Rain Disco",
    timeSlot: ["01:00 PM", "02:00 PM", "03:00 PM", "04:00 PM", "05:00 PM"],
    rideDuration: 30,
  },
];

interface ParkSeedPreset {
  location: string;
  rides: MediaItem[];
  events: EventItem[];
  liveWaitTimes: WaitTimeItem[];
  waveRainDance: WaveRainItem[];
  maintenanceLog: MaintenanceItem[];
  zones: ParkMapZone[];
  places: ParkMapPlace[];
  dining: DiningOutlet[];
}

const PARK_PRESETS: Record<string, ParkSeedPreset> = {
  /* ===================== WONDERLA BENGALURU ===================== */
  bengaluru: {
    location: "28th Km, Mysore Road, Bengaluru, Karnataka",
    rides: [
      {
        img: "/wonderla/rides/mission-interstellar.jpg",
        title: "Mission Interstellar",
        description:
          "India's largest flying theatre — soar past distant galaxies on a massive 4K domed screen with motion seats!",
        tags: ["High Thrill", "Space Theme", "4K Clarity"],
        minHeight: "120 cm",
        directions: "Walk straight past Dome Plaza into the High-Thrill Land Zone.",
      },
      {
        img: "",
        title: "Recoil",
        description:
          "India's first reverse-looping roller coaster — plunge forwards and launch all the way back through cobra rolls!",
        tags: ["High Thrill", "Roller Coaster"],
        minHeight: "140 cm",
        directions: "Follow the East Thrill Avenue past Wonderla Bamba toward the red coaster loop.",
      },
      {
        img: "",
        title: "Flash Tower",
        description:
          "Shoot 40 metres skyward and freefall with breathtaking views across Wonderla Bengaluru!",
        tags: ["High Thrill", "Drop Tower"],
        minHeight: "135 cm",
        directions: "Located beside Recoil in the High-Thrill Land Zone.",
      },
      {
        img: "",
        title: "Maverick",
        description:
          "Twist, turn, and spin upside down in unpredictable 360-degree mid-air flips!",
        tags: ["High Thrill", "Spinning Ride"],
        minHeight: "135 cm",
        directions: "Head past Chillies Restaurant into the East Thrill Plaza.",
      },
      {
        img: "",
        title: "Drop Zone",
        description:
          "Ascend steadily to the skyline before experiencing a pulse-racing sudden plunge!",
        tags: ["High Thrill", "Freefall"],
        minHeight: "135 cm",
        directions: "Adjacent to Maverick along the Land Zone thrill circuit.",
      },
      {
        img: "",
        title: "Equinox",
        description:
          "A monster pendulum swing that rockets 70 feet high while rotating riders full 360 degrees!",
        tags: ["High Thrill", "Pendulum"],
        minHeight: "135 cm",
        directions: "High-Thrill Land Zone beside Drop Zone and Recoil.",
      },
      {
        img: "",
        title: "Y-Scream",
        description:
          "A dizzying 360-degree thrill fest combining extreme swings and high-altitude spins!",
        tags: ["High Thrill", "360 Spin"],
        minHeight: "135 cm",
        directions: "High-Thrill Zone near Maverick.",
      },
      {
        img: "",
        title: "Techno Jump",
        description:
          "Dynamic radial capsules that bounce and spin rapidly with thrilling hydraulic hops!",
        tags: ["High Thrill", "Bounce Spinner"],
        minHeight: "125 cm",
        directions: "Central Land Thrill Plaza beside Tarantula.",
      },
      {
        img: "",
        title: "Tarantula",
        description:
          "Suspended robotic spider arms that whip and swirl riders high through the air!",
        tags: ["High Thrill", "Suspended Spin"],
        minHeight: "130 cm",
        directions: "Land Thrill Zone near Techno Jump.",
      },
      {
        img: "",
        title: "Bullet & Twisters",
        description:
          "Multi-looping tube and body water slides packed with high-speed tunnels and twists!",
        tags: ["Water Thrill", "Tube Slides"],
        minHeight: "120 cm",
        directions: "Water Zone high-slide tower next to Drop Loop.",
      },
      {
        img: "",
        title: "Mini Venice",
        description:
          "A gentle, colourful Venice-gondola inspired family boat ride crafted for younger children!",
        tags: ["Kids Ride", "Gentle"],
        minHeight: "85 cm",
        directions: "Kids Zone plaza near Magic Mushroom.",
      },
      {
        img: "",
        title: "Mini Pirate Ship",
        description:
          "A kid-sized rocking pirate galleon offering gentle zero-G giggles for young explorers!",
        tags: ["Kids Ride", "Family Fun"],
        minHeight: "90 cm",
        directions: "Kids Zone courtyard next to Mini Venice.",
      },
      {
        img: "",
        title: "Merry Ghost",
        description:
          "A friendly, colourful ghost-themed merry-go-round loved by toddlers and kids!",
        tags: ["Kids Ride", "Carousel"],
        minHeight: "85 cm",
        directions: "Kids Zone beside Carousel.",
      },
      {
        img: "",
        title: "Jumping Frog",
        description:
          "Joyful vertical hopping ride that bounces little explorers safely up and down!",
        tags: ["Kids Ride", "Bounce"],
        minHeight: "85 cm",
        directions: "Kids Zone next to Flying Jumbo.",
      },
      {
        img: "/wonderla/rides/drop-loop.jpg",
        title: "Drop Loop",
        description:
          "Step into a launch capsule, drop down a near-vertical chute, and whip around a 360-degree water loop!",
        tags: ["Water Thrill", "Vertical Slide"],
        minHeight: "135 cm",
        directions: "Enter the Water Zone via the Locker Plaza and head to the central slide tower.",
      },
      {
        img: "/wonderla/rides/boomerang.jpg",
        title: "Boomerang",
        description:
          "Shoot down a closed tunnel into a giant half-pipe wall and swoop backwards like a boomerang!",
        tags: ["Water Thrill", "Closed Tunnel"],
        minHeight: "125 cm",
        directions: "South Water Zone, right next to Harakiri and Lazy River.",
      },
      {
        img: "/wonderla/rides/harakiri.jpg",
        title: "Harakiri",
        description:
          "Plunge down a steep dual-drop chute on a raft, glide up the rebound ramp, and splash to the finish!",
        tags: ["Water Thrill", "Dual Drop"],
        minHeight: "125 cm",
        directions: "South Water Zone, immediately beside Boomerang.",
      },
      {
        img: "/wonderla/rides/jungle-lagoon.jpg",
        title: "Jungle Lagoon",
        description:
          "Climb a vibrant jungle treehouse, dash down family slides, and dodge the giant tipping water bucket!",
        tags: ["Water Ride", "Family Fun"],
        minHeight: "90 cm",
        directions: "Central Water Zone, between Wave Pool and Lazy River.",
      },
      {
        img: "/wonderla/rides/lazy-river.jpg",
        title: "Lazy River",
        description:
          "Float peacefully on rubber tubes along a winding tropical river shaded by lush park greenery.",
        tags: ["Water Ride", "Relaxing Drift"],
        minHeight: "90 cm",
        directions: "Walk past Wave Pool toward the southern Water Zone promenade.",
      },
      {
        img: "/wonderla/rides/uphill-racers.jpg",
        title: "Uphill Racers",
        description:
          "Race head-to-head on high-speed foam mats over uphill water-jet hills and thrilling curves!",
        tags: ["Water Thrill", "Racing Slides"],
        minHeight: "120 cm",
        directions: "Water Zone slide cluster near Drop Loop.",
      },
      {
        img: "/wonderla/rides/fun-racers.jpg",
        title: "Fun Racers",
        description:
          "Multi-lane mat racer built for friendly family competitions and splashy photo finishes!",
        tags: ["Water Ride", "Family Fun"],
        minHeight: "110 cm",
        directions: "Located beside Uphill Racers in the Water Zone.",
      },
      {
        img: "/wonderla/rides/flying-jumbo.jpg",
        title: "Flying Jumbo",
        description:
          "Pilot your own colourful flying elephant up and down on a joyful circular flight!",
        tags: ["Kids Ride", "Family Fun"],
        minHeight: "85 cm",
        directions: "Kids Zone plaza, just left of Dome Plaza.",
      },
      {
        img: "/wonderla/rides/carousel.jpg",
        title: "Carousel",
        description:
          "Classic double-deck musical merry-go-round with brightly painted horses for little explorers.",
        tags: ["Kids Ride", "Classic"],
        minHeight: "85 cm",
        directions: "Front Kids Zone courtyard near Entrance Plaza.",
      },
      {
        img: "/wonderla/rides/mini-express.jpg",
        title: "Mini Express",
        description:
          "All aboard a cheerful mini toy-train journey chugging around the landscaped Kids Zone loop!",
        tags: ["Kids Ride", "Toy Train"],
        minHeight: "85 cm",
        directions: "Kids Zone walkway beside Carousel.",
      },
      {
        img: "/wonderla/rides/magic-mushroom.jpg",
        title: "Magic Mushroom",
        description:
          "Whirl around a giant enchanted mushroom riding friendly forest bugs and colourful bees!",
        tags: ["Kids Ride", "Garden Theme"],
        minHeight: "85 cm",
        directions: "Kids Zone garden corner next to Mini Express.",
      },
      {
        img: "/wonderla/rides/kiddies-wheel.jpg",
        title: "Kiddies Wheel",
        description:
          "A cheerful miniature giant wheel offering young guests gentle views above the Kids Zone.",
        tags: ["Kids Ride", "Mini Ferris"],
        minHeight: "85 cm",
        directions: "Central Kids Zone near Flying Jumbo.",
      },
      {
        img: "/wonderla/rides/funky-monkey.jpg",
        title: "Funky Monkey",
        description:
          "A playful 5-metre bounce-and-drop tower crafted specially for kids' first thrill ride!",
        tags: ["Kids Ride", "Mini Drop"],
        minHeight: "95 cm",
        directions: "Kids Zone next to Kiddies Wheel.",
      },
    ],
    events: [
      {
        img: "",
        time: "12:00 PM",
        title: "Pirate's Show",
        description:
          "Captain Hook's Revenge — high-energy live stunt and music spectacle at Dome Plaza.",
        tags: ["Live Show", "Family"],
      },
      {
        img: "",
        time: "04:00 PM",
        title: "Chikku & Friends Parade",
        description:
          "Meet Chikku the Wonderla mascot and vibrant dancers winding through the Central Promenade.",
        tags: ["Parade", "Kids"],
      },
      {
        img: "",
        time: "06:15 PM",
        title: "Musical Fountain & Laser Show",
        description:
          "Choreographed dancing water jets, lights, and music to wrap up your Wonderla Bengaluru day.",
        tags: ["Evening Show", "Finale"],
      },
    ],
    liveWaitTimes: [
      { img: "/wonderla/rides/mission-interstellar.jpg", title: "Mission Interstellar", description: "4K flying space theatre.", time: 10 },
      { img: "", title: "Recoil", description: "Reverse-looping roller coaster.", time: 30 },
      { img: "", title: "Flash Tower", description: "40m sky-high drop tower.", time: 20 },
      { img: "/wonderla/rides/drop-loop.jpg", title: "Drop Loop", description: "Vertical-capsule water loop.", time: 25 },
      { img: "/wonderla/rides/boomerang.jpg", title: "Boomerang", description: "Half-pipe water slide.", time: 20 },
      { img: "/wonderla/rides/harakiri.jpg", title: "Harakiri", description: "Dual-drop water raft slide.", time: 15 },
      { img: "/wonderla/rides/jungle-lagoon.jpg", title: "Jungle Lagoon", description: "Treehouse & water slides.", time: 10 },
      { img: "/wonderla/rides/carousel.jpg", title: "Carousel", description: "Classic kids favourite.", time: 3 },
    ],
    waveRainDance: SHARED_WAVE_RAIN,
    maintenanceLog: [
      { ride: "Mission Interstellar", lastService: "12/10/2026", checks: "6" },
      { ride: "Recoil", lastService: "12/10/2026", checks: "7" },
      { ride: "Flash Tower", lastService: "11/10/2026", checks: "6" },
      { ride: "Drop Loop", lastService: "12/10/2026", checks: "5" },
      { ride: "Boomerang", lastService: "11/10/2026", checks: "5" },
      { ride: "Harakiri", lastService: "11/10/2026", checks: "6" },
      { ride: "Carousel", lastService: "12/10/2026", checks: "4" },
    ],
    zones: [
      {
        name: "Land & High-Thrill Zone",
        description:
          "Home to Recoil, Mission Interstellar, Flash Tower, Maverick, and Drop Zone.",
      },
      {
        name: "Water Zone",
        description:
          "Twin Wave Pools, Rain Disco, Drop Loop, Boomerang, Harakiri, Jungle Lagoon, and Lazy River.",
      },
      {
        name: "Kids Zone",
        description:
          "Gentle attractions for young adventurers — Carousel, Flying Jumbo, Mini Express, and Funky Monkey.",
      },
    ],
    places: [
      makePlace("bengaluru", "Entrance / Exit", "Entrance", 24, 30, "Main ticketing gate, EZ Pay counter, and welcome plaza.", { lat: 12.83585, lng: 77.40175 }),
      makePlace("bengaluru", "Park View Restaurant", "Dining", 11, 27, "Right beside the Entrance Plaza overlooking the front park gardens.", { lat: 12.83545, lng: 77.40125 }),
      makePlace("bengaluru", "Chillies Restaurant", "Dining", 36, 36, "Central Plaza dining hall for biryanis, tandoor, and Indo-Chinese favourites.", { lat: 12.834608, lng: 77.401306 }),
      makePlace("bengaluru", "Greens Restaurant", "Dining", 44, 34, "Pure vegetarian restaurant opposite Termite Coaster in Central Plaza.", { lat: 12.83479, lng: 77.401936 }),
      makePlace("bengaluru", "Dome Plaza", "Attraction", 31, 29, "Central event amphitheatre for live shows and mascot parades.", { lat: 12.834168, lng: 77.401038 }),
      makePlace("bengaluru", "Mission Interstellar", "Ride", 42, 24, "Head straight from Dome Plaza to the cosmic dome building.", { lat: 12.83495, lng: 77.40085 }),
      makePlace("bengaluru", "Recoil", "Ride", 77, 30, "Walk east along the Land Thrill Avenue to the signature red coaster tower.", { lat: 12.832685, lng: 77.401272 }),
      makePlace("bengaluru", "Flash Tower", "Ride", 71, 34, "Tall drop tower right beside Recoil in the High-Thrill Land Zone.", { lat: 12.83312, lng: 77.40105 }),
      makePlace("bengaluru", "Wave Pool", "Water rides", 17, 46, "Enter Water Zone past Locker Plaza — twin Wave Pools are straight ahead.", { lat: 12.834654, lng: 77.400077 }),
      makePlace("bengaluru", "Lazy River", "Water rides", 49, 57, "Follow the water promenade south from Wave Pool to the float entry deck.", { lat: 12.833405, lng: 77.400034 }),
      makePlace("bengaluru", "Drop Loop", "Water rides", 48, 29, "Water Zone central slide tower beside Uphill Racers.", { lat: 12.83432, lng: 77.39962 }),
      makePlace("bengaluru", "Boomerang", "Water rides", 58, 58, "South Water Zone thrill slide next to Harakiri.", { lat: 12.83305, lng: 77.39945 }),
      makePlace("bengaluru", "Harakiri", "Water rides", 58, 61, "Adjacent to Boomerang in the South Water Zone.", { lat: 12.83288, lng: 77.39958 }),
      makePlace("bengaluru", "First Aid", "Facility", 48, 37, "Medical & First Aid bay located centrally beside Dome Plaza and lockers.", { lat: 12.83438, lng: 77.40072 }),
    ],
    dining: [
      {
        img: "/wonderla/restaurants/galaxy-ac.jpg",
        name: "Galaxy AC Restaurant",
        cuisine: "Veg & Non-Veg Buffet",
        description:
          "Air-conditioned galaxy-themed buffet hall serving 20+ vegetarian and non-vegetarian Indian and continental dishes.",
        directions: "Located beside Dome Plaza in the Central Dining Arcade.",
        directionsUrl: "",
        lat: 12.83442,
        lng: 77.40118,
        tags: ["Unlimited Buffet", "Air-Conditioned"],
        items: [
          { name: "Unlimited Veg Buffet", price: "₹499", veg: true, img: "" },
          { name: "Unlimited Non-Veg Buffet", price: "₹599", veg: false, img: "" },
        ],
      },
      {
        img: "/wonderla/restaurants/park-view.jpg",
        name: "Park View Restaurant",
        cuisine: "South Indian Breakfast",
        description:
          "Kickstart your morning with fluffy idlis, crispy dosas, vadas, and fresh filter coffee overlooking the entrance lawns.",
        directions: "Just inside the Main Entrance Plaza on the left.",
        directionsUrl: "",
        lat: 12.83545,
        lng: 77.40125,
        tags: ["Breakfast", "South Indian"],
        items: [
          { name: "Idli Vada Combo", price: "₹110", veg: true, img: "" },
          { name: "Masala Dosa", price: "₹150", veg: true, img: "" },
          { name: "Bread Omelette", price: "₹120", veg: false, img: "" },
          { name: "Filter Coffee", price: "₹60", veg: true, img: "" },
        ],
      },
      {
        img: "/wonderla/restaurants/greens.jpg",
        name: "Greens Restaurant",
        cuisine: "Pure Vegetarian",
        description:
          "Exclusive pure-veg restaurant serving aromatic veg biryanis, paneer curries, tandoori rotis, and Chinese stir-fries.",
        directions: "Opposite Termite Coaster along Central Plaza.",
        directionsUrl: "",
        lat: 12.83479,
        lng: 77.401936,
        tags: ["Pure Veg", "Indian & Chinese"],
        items: [
          { name: "Veg Dum Biryani", price: "₹240", veg: true, img: "" },
          { name: "Paneer Butter Masala & Naan", price: "₹250", veg: true, img: "" },
          { name: "Veg Hakka Noodles", price: "₹180", veg: true, img: "" },
          { name: "Paneer Tikka", price: "₹240", veg: true, img: "" },
        ],
      },
      {
        img: "/wonderla/restaurants/chillies.jpg",
        name: "Chillies Restaurant",
        cuisine: "Indian & Oriental",
        description:
          "Popular Central Plaza restaurant featuring dum biryanis, clay-oven kebabs, and sizzling Oriental wok dishes.",
        directions: "Central Plaza near Dome Plaza and the High-Thrill walkway.",
        directionsUrl: "",
        lat: 12.834608,
        lng: 77.401306,
        tags: ["Biryani", "Tandoor & Wok"],
        items: [
          { name: "Chicken Dum Biryani", price: "₹320", veg: false, img: "" },
          { name: "Chicken Tikka", price: "₹280", veg: false, img: "" },
          { name: "Veg Fried Rice", price: "₹180", veg: true, img: "" },
        ],
      },
      {
        img: "/wonderla/restaurants/courtyard.jpg",
        name: "Courtyard Restaurant",
        cuisine: "South Indian Buffet",
        description:
          "Inspired by traditional courtyard homes, serving a hearty buffet spread of authentic Southern delicacies.",
        directions: "Next to Insanity and Hurricane in the Land Zone.",
        directionsUrl: "",
        lat: 12.83392,
        lng: 77.40148,
        tags: ["Buffet", "South Indian"],
        items: [
          { name: "South Indian Veg Buffet", price: "₹450", veg: true, img: "" },
          { name: "South Indian Non-Veg Buffet", price: "₹520", veg: false, img: "" },
        ],
      },
      {
        img: "/wonderla/restaurants/waves.jpg",
        name: "Waves Restaurant",
        cuisine: "Poolside Multi-Cuisine",
        description:
          "Refuel right beside the Wave Pool with warm biryanis, grilled snacks, noodles, and chilled beverages.",
        directions: "Water Zone promenade directly overlooking Wave Pool 1.",
        directionsUrl: "",
        lat: 12.83458,
        lng: 77.40025,
        tags: ["Wave Pool View", "Multi-Cuisine"],
        items: [
          { name: "Veg Biryani", price: "₹240", veg: true, img: "" },
          { name: "Chilli Chicken & Fried Rice", price: "₹310", veg: false, img: "" },
          { name: "Tandoori Platter", price: "₹340", veg: false, img: "" },
        ],
      },
      {
        img: "/wonderla/restaurants/smoke-grill.jpg",
        name: "Smoke & Grill",
        cuisine: "BBQ & Shawarma",
        description:
          "Smoky tandoori tikkas straight off the grill plus Arabian shawarma rolls wrapped in warm roomali roti.",
        directions: "Near Central Food Court between Land and Water Zones.",
        directionsUrl: "",
        lat: 12.83425,
        lng: 77.40055,
        tags: ["BBQ", "Shawarma"],
        items: [
          { name: "Tandoori Chicken Tikka", price: "₹260", veg: false, img: "" },
          { name: "Chicken Shawarma Roll", price: "₹180", veg: false, img: "" },
          { name: "Veg Seekh Kebab", price: "₹200", veg: true, img: "" },
        ],
      },
      {
        img: "/wonderla/restaurants/chaat-galli.jpg",
        name: "Chaat Galli",
        cuisine: "Indian Street Food",
        description:
          "Crispy pani puri, tangy bhel puri, sizzling pav bhaji, and evening tea snacks at the Entrance Food Court.",
        directions: "Entrance Plaza Food Court (open afternoon through closing).",
        directionsUrl: "",
        lat: 12.83555,
        lng: 77.40155,
        tags: ["Chaat", "Evening Snacks"],
        items: [
          { name: "Pani Puri", price: "₹80", veg: true, img: "" },
          { name: "Bhel Puri", price: "₹90", veg: true, img: "" },
          { name: "Butter Pav Bhaji", price: "₹130", veg: true, img: "" },
        ],
      },
    ],
  },

  /* ===================== WONDERLA KOCHI ===================== */
  kochi: {
    location: "Kumarapuram P.O., Pallikkara, Kochi, Kerala",
    rides: [
      {
        img: "",
        title: "Recoil",
        description:
          "India's first reverse-looping roller coaster — soar up a 40m tower and whip backwards through cobra loops!",
        tags: ["High Thrill", "Roller Coaster"],
        minHeight: "140 cm",
        directions: "Follow the hilltop High-Thrill trail past the Central Plaza.",
      },
      {
        img: "",
        title: "Equinox 360",
        description:
          "A massive pendulum arm that swings 70 feet high while rotating riders 360 degrees mid-air!",
        tags: ["High Thrill", "Pendulum"],
        minHeight: "135 cm",
        directions: "Upper Land Zone right alongside Recoil and Space Gun.",
      },
      {
        img: "",
        title: "Flash Tower",
        description:
          "Launch skyward above the Pallikkara hills and feel weightless on a thrilling freefall plunge!",
        tags: ["High Thrill", "Drop Tower"],
        minHeight: "135 cm",
        directions: "Next to Maverick in the Kochi High-Thrill Zone.",
      },
      {
        img: "",
        title: "Sky Wheel",
        description:
          "Wonderla Kochi's iconic 80m-high rooftop Ferris wheel offering sweeping panoramic views of Ernakulam!",
        tags: ["Iconic", "Family Thrill"],
        minHeight: "100 cm",
        directions: "Atop the central landmark tower overlooking the entire park.",
      },
      {
        img: "",
        title: "Wonderla Bamba",
        description:
          "High-speed undulating wave track that whips you forward and backward to upbeat music!",
        tags: ["Land Thrill", "Family"],
        minHeight: "120 cm",
        directions: "Central Land Zone promenade near Crazy Cars.",
      },
      {
        img: "",
        title: "Maverick",
        description:
          "Multi-axis twisting thrill ride that flips and turns riders in every direction!",
        tags: ["High Thrill", "360 Flips"],
        minHeight: "135 cm",
        directions: "Upper Thrill Plaza next to Flash Tower.",
      },
      {
        img: "",
        title: "Space Gun",
        description:
          "Twin counter-rotating gondola arms that lift you upside down and pause thrillingly at the peak!",
        tags: ["High Thrill", "Inversion"],
        minHeight: "135 cm",
        directions: "North Thrill Zone alongside Equinox 360.",
      },
      {
        img: "",
        title: "Vertical Fall",
        description:
          "Plunge straight down a sheer high-speed water slide into a refreshing splashdown lane!",
        tags: ["Water Thrill", "Freefall Slide"],
        minHeight: "135 cm",
        directions: "Water Zone high-slide tower behind Wave Pool.",
      },
      {
        img: "/wonderla/rides/boomerang.jpg",
        title: "Boomerang",
        description:
          "Shoot out of an enclosed chute onto a giant half-pipe wall and slide back like a boomerang!",
        tags: ["Water Thrill", "Half-Pipe"],
        minHeight: "125 cm",
        directions: "East Water Zone next to Jungle Lagoon.",
      },
      {
        img: "",
        title: "Wonder Splash",
        description:
          "Board a scenic log flume boat through lush hillslopes before plunging down a massive splash chute!",
        tags: ["Water Ride", "Family Classic"],
        minHeight: "105 cm",
        directions: "Central slope linking the Land Zone and Water Zone.",
      },
      {
        img: "/wonderla/rides/lazy-river.jpg",
        title: "Rapid River",
        description:
          "Twist and splash through white-water rapids and waterfalls aboard buoyant river rafts!",
        tags: ["Water Ride", "River Rafting"],
        minHeight: "115 cm",
        directions: "Lower Water Zone adjacent to Wave Pool.",
      },
      {
        img: "/wonderla/rides/jungle-lagoon.jpg",
        title: "Jungle Lagoon",
        description:
          "Interactive water play fort with slides, water cannons, and a giant tipping splash bucket!",
        tags: ["Water Ride", "Kids & Family"],
        minHeight: "90 cm",
        directions: "Water Zone beside Waves Restaurant.",
      },
      {
        img: "/wonderla/rides/uphill-racers.jpg",
        title: "Uphill Racers",
        description:
          "High-velocity uphill water-coaster mats built for thrilling multi-lane family races!",
        tags: ["Water Thrill", "Mat Racer"],
        minHeight: "120 cm",
        directions: "South Water Zone below Rain Disco.",
      },
      {
        img: "",
        title: "Dashing Cars",
        description:
          "Classic bumper-car arena where families and friends steer, dodge, and bump for endless laughs!",
        tags: ["Family Ride", "Indoor Arena"],
        minHeight: "105 cm",
        directions: "Central Land Zone beside Adventures of Chikku.",
      },
      {
        img: "/wonderla/rides/carousel.jpg",
        title: "Carousel",
        description:
          "Brightly lit musical merry-go-round for younger children and family photo moments.",
        tags: ["Kids Ride", "Classic"],
        minHeight: "85 cm",
        directions: "Kids Zone plaza near Entrance Walkway.",
      },
      {
        img: "/wonderla/rides/kiddies-wheel.jpg",
        title: "Kiddies Wheel",
        description:
          "Gentle mini Ferris wheel designed for kids to enjoy elevated views without the scare.",
        tags: ["Kids Ride", "Mini Ferris"],
        minHeight: "85 cm",
        directions: "Kids Zone beside Carousel.",
      },
      {
        img: "/wonderla/rides/funky-monkey.jpg",
        title: "Happy Kangaroo",
        description:
          "Joyful hop-and-bounce mini tower ride that makes little ones giggle from start to finish!",
        tags: ["Kids Ride", "Bounce Tower"],
        minHeight: "90 cm",
        directions: "Kids Zone courtyard opposite Park View Restaurant.",
      },
      {
        img: "",
        title: "Insanity",
        description:
          "High-intensity spinning thrill machine built for fearless adrenaline fans!",
        tags: ["High Thrill", "Spinning"],
        minHeight: "135 cm",
        directions: "Upper Hilltop High-Thrill Zone near Equinox 360.",
      },
      {
        img: "",
        title: "Air Racer",
        description:
          "Soar and roll through mid-air loops like a stunt pilot right opposite Vintage Restaurant!",
        tags: ["High Thrill", "Aerobatic"],
        minHeight: "130 cm",
        directions: "Hilltop Thrill Plaza directly opposite Vintage Kitchen Restaurant.",
      },
      {
        img: "",
        title: "Water Pendulum",
        description:
          "Giant sweeping U-shaped water slide that launches rafts high up opposite walls!",
        tags: ["Water Thrill", "Half-Pipe"],
        minHeight: "125 cm",
        directions: "Water Zone beside Boomerang and Vertical Fall.",
      },
      {
        img: "",
        title: "Convoy",
        description:
          "Mini adventure vehicles cruising along a colourful hilly kids track!",
        tags: ["Kids Ride", "Vehicles"],
        minHeight: "85 cm",
        directions: "Kids Zone terrace beside Carousel.",
      },
      {
        img: "",
        title: "Castle Jet",
        description:
          "Fairy-tale castle themed spinning flight ride designed specially for little kids!",
        tags: ["Kids Ride", "Gentle Flight"],
        minHeight: "85 cm",
        directions: "Kids Zone courtyard next to Convoy.",
      },
      {
        img: "/wonderla/rides/flying-jumbo.jpg",
        title: "Flying Jumbo",
        description:
          "Spinning colourful flying elephants rising and dipping gently over the Kids Zone!",
        tags: ["Kids Ride", "Family Fun"],
        minHeight: "85 cm",
        directions: "Kids Zone next to Kiddies Wheel.",
      },
    ],
    events: [
      {
        img: "",
        time: "12:30 PM",
        title: "Adventures of Chikku 3D Show",
        description:
          "Join Chikku in a lively 3D adventure screening inside the air-conditioned Kochi Show Theatre.",
        tags: ["3D Show", "Family"],
      },
      {
        img: "",
        time: "03:30 PM",
        title: "Rain Disco DJ Party",
        description:
          "Dance under warm indoor rain showers synced to high-energy Malayalam, Hindi, and EDM tracks!",
        tags: ["Music & Dance", "Water Zone"],
      },
      {
        img: "",
        time: "05:30 PM",
        title: "Chikku Mascot Meet & Parade",
        description:
          "Evening mascot celebration and photo moments across Wonderla Kochi Central Plaza.",
        tags: ["Parade", "Kids"],
      },
    ],
    liveWaitTimes: [
      { img: "", title: "Recoil", description: "Reverse-looping coaster.", time: 25 },
      { img: "", title: "Sky Wheel", description: "Iconic 80m hilltop Ferris wheel.", time: 15 },
      { img: "", title: "Equinox 360", description: "360-degree giant pendulum.", time: 20 },
      { img: "", title: "Wonder Splash", description: "Scenic log flume water plunge.", time: 18 },
      { img: "/wonderla/rides/boomerang.jpg", title: "Boomerang", description: "Half-pipe water thrill slide.", time: 20 },
      { img: "/wonderla/rides/jungle-lagoon.jpg", title: "Jungle Lagoon", description: "Water treehouse & slides.", time: 10 },
      { img: "/wonderla/rides/carousel.jpg", title: "Carousel", description: "Gentle kids merry-go-round.", time: 5 },
    ],
    waveRainDance: SHARED_WAVE_RAIN,
    maintenanceLog: [
      { ride: "Recoil", lastService: "12/10/2026", checks: "7" },
      { ride: "Sky Wheel", lastService: "12/10/2026", checks: "6" },
      { ride: "Equinox 360", lastService: "11/10/2026", checks: "6" },
      { ride: "Wonder Splash", lastService: "12/10/2026", checks: "5" },
      { ride: "Boomerang", lastService: "11/10/2026", checks: "5" },
      { ride: "Carousel", lastService: "12/10/2026", checks: "4" },
    ],
    zones: [
      {
        name: "Hilltop High-Thrill Zone",
        description:
          "Featuring Recoil, Equinox 360, Flash Tower, Maverick, Space Gun, and the landmark Sky Wheel.",
      },
      {
        name: "Water Zone",
        description:
          "Wave Pool, Rain Disco, Wonder Splash, Rapid River, Vertical Fall, Boomerang, and Jungle Lagoon.",
      },
      {
        name: "Kids & Family Zone",
        description:
          "Dashing Cars, Adventures of Chikku, Carousel, Kiddies Wheel, and Happy Kangaroo.",
      },
    ],
    places: [
      makePlace("kochi", "Entrance / Exit", "Entrance", 13, 30, "Main Pallikkara ticketing plaza, EZ Pay desks, and park entry."),
      makePlace("kochi", "Adventures of Chikku", "Family ride", 26, 44, "Short walk up the central concourse from Entrance Plaza."),
      makePlace("kochi", "Sky Wheel", "Ride", 45, 22, "Iconic rooftop Ferris wheel visible across the entire Kochi park."),
      makePlace("kochi", "Recoil", "Ride", 58, 18, "Upper Hilltop Thrill Zone beside Equinox 360."),
      makePlace("kochi", "Equinox 360", "Ride", 66, 26, "Next to Recoil in the North-East Thrill Plaza."),
      makePlace("kochi", "Dashing Cars", "Family ride", 39, 33, "Indoor bumper-car hall near Central Promenade."),
      makePlace("kochi", "Carousel", "Kids ride", 51, 25, "Kids Zone terrace beside Kiddies Wheel."),
      makePlace("kochi", "Wave Pool", "Water ride", 47, 50, "Heart of Kochi Water Zone next to Waves Restaurant."),
      makePlace("kochi", "Jungle Lagoon", "Water ride", 66, 53, "East Water Zone family splash fort."),
      makePlace("kochi", "Boomerang", "Water ride", 75, 62, "East Water Zone thrill tower past Jungle Lagoon."),
      makePlace("kochi", "Uphill Racers", "Water ride", 23, 71, "South-West Water Zone mat racing slides."),
      makePlace("kochi", "Rain Disco", "Water ride", 41, 61, "Indoor music & warm-rain dance hall below Wave Pool."),
      makePlace("kochi", "Park View Restaurant", "Dining", 22, 34, "Entrance dining terrace serving Kerala & South Indian favourites."),
      makePlace("kochi", "Waves Restaurant", "Dining", 54, 54, "Poolside multi-cuisine dining right beside the Wave Pool."),
      makePlace("kochi", "First Aid", "Facility", 60, 40, "Central medical care & guest assistance station."),
    ],
    dining: [
      {
        img: "/wonderla/restaurants/park-view.jpg",
        name: "Park View Restaurant",
        cuisine: "Kerala & South Indian",
        description:
          "Start your Kochi day with crisp dosas, appam with stew, fluffy idlis, and piping hot Malabar tea.",
        directions: "Just inside the Entrance Plaza along the main walkway.",
        directionsUrl: "",
        tags: ["Breakfast", "Kerala Flavours"],
        items: [
          { name: "Appam & Veg Stew", price: "₹140", veg: true, img: "" },
          { name: "Masala Dosa", price: "₹150", veg: true, img: "" },
          { name: "Egg Roast & Parotta", price: "₹180", veg: false, img: "" },
          { name: "Malabar Tea / Coffee", price: "₹55", veg: true, img: "" },
        ],
      },
      {
        img: "/wonderla/restaurants/waves.jpg",
        name: "Waves Restaurant",
        cuisine: "Poolside Multi-Cuisine",
        description:
          "Convenient poolside dining beside Kochi's Wave Pool serving Thalassery biryani, noodles, and grilled snacks.",
        directions: "Water Zone promenade next to Wave Pool.",
        directionsUrl: "",
        tags: ["Wave Pool View", "Multi-Cuisine"],
        items: [
          { name: "Malabar Chicken Biryani", price: "₹310", veg: false, img: "" },
          { name: "Veg Biryani", price: "₹230", veg: true, img: "" },
          { name: "Chilli Gobi & Fried Rice", price: "₹220", veg: true, img: "" },
        ],
      },
      {
        img: "",
        name: "Spice Garden Restaurant",
        cuisine: "Traditional Kerala Meals",
        description:
          "Authentic Kerala Sadya-style lunches, Malabar curries, biryanis, and coastal seafood specials.",
        directions: "Central Terrace opposite Sky Wheel.",
        directionsUrl: "",
        tags: ["Kerala Meals", "Family Dining"],
        items: [
          { name: "Kerala Veg Meals", price: "₹210", veg: true, img: "" },
          { name: "Kerala Fish Curry Meals", price: "₹290", veg: false, img: "" },
          { name: "Chicken Roast & Parotta", price: "₹280", veg: false, img: "" },
        ],
      },
      {
        img: "",
        name: "Vintage Kitchen Restaurant",
        cuisine: "Indian & Continental Buffet",
        description:
          "Spacious air-conditioned buffet restaurant styled in heritage Kerala timber decor with veg and non-veg spreads.",
        directions: "Hilltop Dining Arcade near Dashing Cars.",
        directionsUrl: "",
        tags: ["Air-Conditioned", "Buffet"],
        items: [
          { name: "Veg Buffet Spread", price: "₹460", veg: true, img: "" },
          { name: "Non-Veg Buffet Spread", price: "₹550", veg: false, img: "" },
        ],
      },
      {
        img: "/wonderla/restaurants/greens.jpg",
        name: "Kaveri Veg Kitchen",
        cuisine: "Pure Vegetarian",
        description:
          "Dedicated pure-vegetarian kitchen offering wholesome South & North Indian thalis, biryanis, and dosa specials.",
        directions: "Near Kids Zone and Carousel terrace.",
        directionsUrl: "",
        tags: ["Pure Veg", "Thalis"],
        items: [
          { name: "South Indian Veg Thali", price: "₹220", veg: true, img: "" },
          { name: "Paneer Pulao", price: "₹230", veg: true, img: "" },
          { name: "Ghee Roast Dosa", price: "₹160", veg: true, img: "" },
        ],
      },
      {
        img: "",
        name: "Wood House Restaurant",
        cuisine: "Quick Bites & Oriental",
        description:
          "Cozy hillside eatery serving hot noodles, fried rice, burgers, and refreshing fruit shakes.",
        directions: "Along the path to Recoil and Equinox 360.",
        directionsUrl: "",
        tags: ["Quick Bites", "Chinese & Snacks"],
        items: [
          { name: "Veg Schezwan Noodles", price: "₹190", veg: true, img: "" },
          { name: "Crispy Chicken Burger", price: "₹210", veg: false, img: "" },
          { name: "Fresh Lime Cooler", price: "₹70", veg: true, img: "" },
        ],
      },
      {
        img: "",
        name: "Food Court",
        cuisine: "Snacks, Chaats & Ice Cream",
        description:
          "Fast-service snacks, sandwiches, chaats, popcorn, and chilled desserts near the Central Plaza.",
        directions: "Central Plaza near First Aid and locker bay.",
        directionsUrl: "",
        tags: ["Snacks", "Desserts"],
        items: [
          { name: "Veg Club Sandwich", price: "₹140", veg: true, img: "" },
          { name: "French Fries", price: "₹110", veg: true, img: "" },
          { name: "Ice Cream Sundae", price: "₹130", veg: true, img: "" },
        ],
      },
      {
        img: "/wonderla/restaurants/chaat-galli.jpg",
        name: "Thattukada",
        cuisine: "Malabar Street Food",
        description:
          "Authentic Kerala street-food counter serving hot Pazham Pori, Chatti Pathiri, Shawarma Pockets, and Sulaimani tea!",
        directions: "Central Plaza promenade near Adventures of Chikku.",
        directionsUrl: "",
        tags: ["Kerala Street Food", "Evening Snacks"],
        items: [
          { name: "Pazham Pori (Banana Fritters)", price: "₹85", veg: true, img: "" },
          { name: "Malabar Chatti Pathiri", price: "₹150", veg: false, img: "" },
          { name: "Shawarma Pocket", price: "₹170", veg: false, img: "" },
          { name: "Spiced Sulaimani Tea", price: "₹50", veg: true, img: "" },
        ],
      },
    ],
  },

  /* ===================== WONDERLA HYDERABAD ===================== */
  hyderabad: {
    location: "Nehru Outer Ring Road, Exit 13, Raviryal, Hyderabad, Telangana",
    rides: [
      {
        img: "",
        title: "Recoil",
        description:
          "Reverse-looping mega roller coaster launching you forwards and backwards at heart-pounding speed!",
        tags: ["High Thrill", "Roller Coaster"],
        minHeight: "140 cm",
        directions: "Central Land Thrill Zone southwest of Sky Wheel.",
      },
      {
        img: "/wonderla/rides/mission-interstellar.jpg",
        title: "Mission Interstellar",
        description:
          "Epic 4K space-flight simulator where hydraulic seats lift you into a massive domed cosmic screen!",
        tags: ["High Thrill", "Space Theme", "4K Clarity"],
        minHeight: "120 cm",
        directions: "North-West Land Zone past the Sky Wheel plaza.",
      },
      {
        img: "",
        title: "Maverick",
        description:
          "Wild 360-degree spinning and inverting thrill ride built for true adrenaline seekers!",
        tags: ["High Thrill", "Inversion"],
        minHeight: "135 cm",
        directions: "North Land Zone right beside Sky Wheel.",
      },
      {
        img: "",
        title: "Equinox",
        description:
          "Giant pendulum wheel that rockets 70 feet into the Hyderabad sky while spinning upside down!",
        tags: ["High Thrill", "Pendulum"],
        minHeight: "135 cm",
        directions: "High-Thrill Zone adjacent to Maverick.",
      },
      {
        img: "",
        title: "Twin Flip T-Rex",
        description:
          "Twin giant robotic arms that whip and flip riders through exhilarating mid-air loops!",
        tags: ["High Thrill", "Twin Arms"],
        minHeight: "135 cm",
        directions: "North-West Thrill Avenue near Mission Interstellar.",
      },
      {
        img: "",
        title: "Techno Jump",
        description:
          "High-energy bouncing radial spinner with sudden hydraulic hops synced to pulsing music!",
        tags: ["High Thrill", "Bounce Spinner"],
        minHeight: "125 cm",
        directions: "Land Thrill Zone near Recoil.",
      },
      {
        img: "",
        title: "Space Jam",
        description:
          "Twisting, elevating thrill ride combining rapid spins with soaring air-time swoops!",
        tags: ["High Thrill", "Spinning"],
        minHeight: "130 cm",
        directions: "Central Thrill Circuit beside Techno Jump.",
      },
      {
        img: "",
        title: "Sky Wheel",
        description:
          "Soar above Raviryal aboard Wonderla Hyderabad's landmark elevated giant Ferris wheel!",
        tags: ["Iconic", "Family Thrill"],
        minHeight: "100 cm",
        directions: "Centerpiece tower directly visible from Entrance Plaza.",
      },
      {
        img: "",
        title: "Wonder Splash",
        description:
          "Scenic water boat flume climbing high before plunging into a refreshing giant splash!",
        tags: ["Water Ride", "Log Flume"],
        minHeight: "105 cm",
        directions: "Water Zone entrance path near Wave Pool.",
      },
      {
        img: "/wonderla/rides/boomerang.jpg",
        title: "Boomerang",
        description:
          "Closed-tunnel plunge into a vertical half-pipe wall that sends your raft soaring back!",
        tags: ["Water Thrill", "Closed Tunnel"],
        minHeight: "125 cm",
        directions: "East Water Zone right beside Harakiri.",
      },
      {
        img: "/wonderla/rides/harakiri.jpg",
        title: "Harakiri",
        description:
          "High-speed dual-drop water raft slide delivering two adrenaline-packed surges in one ride!",
        tags: ["Water Thrill", "Dual Drop"],
        minHeight: "125 cm",
        directions: "East Water Zone next to Boomerang.",
      },
      {
        img: "/wonderla/rides/lazy-river.jpg",
        title: "Lazy River",
        description:
          "Unwind on floating tubes drifting lazily around Hyderabad's sunlit tropical water park.",
        tags: ["Water Ride", "Relaxing Drift"],
        minHeight: "90 cm",
        directions: "South Water Zone between Wave Pool and Harakiri.",
      },
      {
        img: "/wonderla/rides/uphill-racers.jpg",
        title: "Uphill Racers",
        description:
          "Water-jet propelled uphill mat racer for thrilling side-by-side family competitions!",
        tags: ["Water Thrill", "Mat Racer"],
        minHeight: "120 cm",
        directions: "Water Zone tower beside Fun Racers.",
      },
      {
        img: "/wonderla/rides/fun-racers.jpg",
        title: "Fun Racers",
        description:
          "Multi-lane gentle racer slides built for big smiles and friendly splash finishes!",
        tags: ["Water Ride", "Family Fun"],
        minHeight: "110 cm",
        directions: "Water Zone next to Uphill Racers.",
      },
      {
        img: "",
        title: "Crazy Cars",
        description:
          "Family bumper-car arena where everyone can spin, steer, and laugh together!",
        tags: ["Family Ride", "Indoor"],
        minHeight: "105 cm",
        directions: "Central Plaza near Entrance Arcade.",
      },
      {
        img: "",
        title: "Adventures of Chikku",
        description:
          "Indoor 3D cinematic ride following Wonderla mascot Chikku on a magical park quest!",
        tags: ["Family Ride", "3D Theatre"],
        minHeight: "85 cm",
        directions: "Central Plaza beside Galaxy AC Restaurant.",
      },
      {
        img: "/wonderla/rides/carousel.jpg",
        title: "Carousel",
        description:
          "Colourful classic merry-go-round loved by toddlers and young families.",
        tags: ["Kids Ride", "Classic"],
        minHeight: "85 cm",
        directions: "Kids Zone plaza just south of Sky Wheel.",
      },
      {
        img: "/wonderla/rides/kiddies-wheel.jpg",
        title: "Kiddies Wheel",
        description:
          "Child-sized giant wheel offering gentle circular views across the Kids Zone.",
        tags: ["Kids Ride", "Mini Ferris"],
        minHeight: "85 cm",
        directions: "Kids Zone beside Carousel.",
      },
      {
        img: "/wonderla/rides/flying-jumbo.jpg",
        title: "Flying Jumbo",
        description:
          "Whirl around riding cheerful flying elephants that swoop gently up and down!",
        tags: ["Kids Ride", "Family Fun"],
        minHeight: "85 cm",
        directions: "Kids Zone courtyard next to Kiddies Wheel.",
      },
      {
        img: "",
        title: "G-Fall",
        description:
          "Heart-pounding vertical freefall drop tower launching you down from the Hyderabad skyline!",
        tags: ["High Thrill", "Freefall"],
        minHeight: "135 cm",
        directions: "High-Thrill Land Zone beside Recoil.",
      },
      {
        img: "",
        title: "Hyperverse",
        description:
          "Immersive 3D metaverse sensory experience combining surround visuals and special effects!",
        tags: ["3D Experience", "Family Thrill"],
        minHeight: "100 cm",
        directions: "Central Plaza indoor attraction beside Mission Interstellar.",
      },
      {
        img: "/wonderla/rides/drop-loop.jpg",
        title: "Drop Loop",
        description:
          "Step into a launch capsule, plunge down a vertical chute, and whip through an inclined water loop!",
        tags: ["Water Thrill", "Vertical Slide"],
        minHeight: "135 cm",
        directions: "East Water Zone slide deck next to Boomerang.",
      },
      {
        img: "",
        title: "Rainbow Loooops",
        description:
          "High-speed colourful looping body slides twisting down into a bright splash pool!",
        tags: ["Water Thrill", "Looping Slides"],
        minHeight: "120 cm",
        directions: "Water Zone slide tower alongside Drop Loop.",
      },
      {
        img: "",
        title: "Mammoth",
        description:
          "Wide multi-person family raft water slide packed with giant sweeping curves and drops!",
        tags: ["Water Ride", "Family Raft"],
        minHeight: "110 cm",
        directions: "South-East Water Zone beside Harakiri.",
      },
      {
        img: "/wonderla/rides/jungle-lagoon.jpg",
        title: "Pirate Lagoon",
        description:
          "Interactive pirate-themed water fort with shallow slides, sprayers, and splash buckets!",
        tags: ["Water Ride", "Kids & Family"],
        minHeight: "90 cm",
        directions: "Central Water Zone right next to Wave Pool.",
      },
      {
        img: "",
        title: "Mini Pirate Ship",
        description:
          "Child-sized rocking pirate ship for gentle, giggly zero-G thrills!",
        tags: ["Kids Ride", "Gentle"],
        minHeight: "85 cm",
        directions: "Kids Zone next to Carousel.",
      },
      {
        img: "/wonderla/rides/mini-express.jpg",
        title: "Circus Train",
        description:
          "Cheerful circus-themed toy train chugging around the landscaped Kids Zone loop!",
        tags: ["Kids Ride", "Toy Train"],
        minHeight: "85 cm",
        directions: "Kids Zone courtyard next to Flying Jumbo.",
      },
    ],
    events: [
      {
        img: "",
        time: "12:00 PM",
        title: "Adventures of Chikku Live & 3D",
        description:
          "Fun-filled mascot welcome and 3D theatre experience at Hyderabad Central Plaza.",
        tags: ["Live Show", "Family"],
      },
      {
        img: "",
        time: "03:30 PM",
        title: "Rain Disco DJ Splash",
        description:
          "Non-stop Tollywood, Bollywood, and EDM dance party under laser lights and warm showers!",
        tags: ["DJ Party", "Water Zone"],
      },
      {
        img: "",
        time: "06:15 PM",
        title: "Evening Mascot Parade",
        description:
          "Festive character parade and photo zone along the Grand Entrance Boulevard.",
        tags: ["Parade", "Kids"],
      },
    ],
    liveWaitTimes: [
      { img: "", title: "Recoil", description: "Reverse-looping roller coaster.", time: 30 },
      { img: "/wonderla/rides/mission-interstellar.jpg", title: "Mission Interstellar", description: "4K flying space theatre.", time: 15 },
      { img: "", title: "Maverick", description: "360-degree inverting thrill ride.", time: 20 },
      { img: "", title: "Sky Wheel", description: "Landmark elevated Ferris wheel.", time: 12 },
      { img: "/wonderla/rides/boomerang.jpg", title: "Boomerang", description: "Closed-tunnel water half-pipe.", time: 22 },
      { img: "/wonderla/rides/harakiri.jpg", title: "Harakiri", description: "Dual-drop water slide.", time: 18 },
      { img: "/wonderla/rides/carousel.jpg", title: "Carousel", description: "Kids classic merry-go-round.", time: 4 },
    ],
    waveRainDance: SHARED_WAVE_RAIN,
    maintenanceLog: [
      { ride: "Recoil", lastService: "12/10/2026", checks: "7" },
      { ride: "Mission Interstellar", lastService: "12/10/2026", checks: "6" },
      { ride: "Maverick", lastService: "11/10/2026", checks: "6" },
      { ride: "Sky Wheel", lastService: "12/10/2026", checks: "6" },
      { ride: "Boomerang", lastService: "11/10/2026", checks: "5" },
      { ride: "Harakiri", lastService: "11/10/2026", checks: "5" },
    ],
    zones: [
      {
        name: "Land & High-Thrill Zone",
        description:
          "Action-packed zone with Recoil, Mission Interstellar, Maverick, Equinox, Twin Flip T-Rex, and Sky Wheel.",
      },
      {
        name: "Water Zone",
        description:
          "Wave Pool, Rain Disco, Wonder Splash, Boomerang, Harakiri, Lazy River, and Uphill Racers.",
      },
      {
        name: "Kids & Family Zone",
        description:
          "Crazy Cars, Adventures of Chikku, Carousel, Kiddies Wheel, and Flying Jumbo.",
      },
    ],
    places: [
      makePlace("hyderabad", "Entrance / Exit", "Entrance", 83, 29, "ORR Exit 13 main gate, EZ Pay counters, and guest relations."),
      makePlace("hyderabad", "Mission Interstellar", "Ride", 29, 13, "North-West Thrill Zone cosmic dome past Sky Wheel."),
      makePlace("hyderabad", "Maverick", "Ride", 58, 17, "North Thrill Plaza immediately east of Sky Wheel."),
      makePlace("hyderabad", "Sky Wheel", "Ride", 48, 23, "Central landmark tower overlooking Wonderla Hyderabad."),
      makePlace("hyderabad", "Kiddies Wheel", "Kids ride", 49, 31, "Kids Zone courtyard just south of Sky Wheel."),
      makePlace("hyderabad", "Recoil", "Ride", 32, 37, "West Thrill Avenue — follow signs for the reverse-looping coaster."),
      makePlace("hyderabad", "Equinox", "Ride", 20, 40, "West Thrill Zone beside Recoil."),
      makePlace("hyderabad", "Wave Pool", "Water ride", 25, 78, "South-West Water Zone main plaza."),
      makePlace("hyderabad", "Lazy River", "Water ride", 45, 75, "South Water Zone meandering beside Wave Pool."),
      makePlace("hyderabad", "Boomerang", "Water ride", 59, 59, "Central-East Water Zone high-slide deck."),
      makePlace("hyderabad", "Harakiri", "Water ride", 60, 65, "Right next to Boomerang in the Water Zone."),
      makePlace("hyderabad", "Park View Restaurant", "Dining", 72, 33, "Near Entrance Plaza serving breakfast & Hyderabadi combos."),
      makePlace("hyderabad", "Waves Restaurant", "Dining", 35, 72, "Poolside dining hall overlooking Hyderabad Wave Pool."),
      makePlace("hyderabad", "First Aid", "Facility", 58, 86, "Medical bay and emergency assistance center in South Plaza."),
    ],
    dining: [
      {
        img: "/wonderla/restaurants/park-view.jpg",
        name: "Park View Restaurant",
        cuisine: "South Indian & Tiffins",
        description:
          "Hot idlis, pesarattu, crispy dosas, punugulu, and filter coffee right beside the entrance lawns.",
        directions: "Just inside the Entrance Plaza on the main concourse.",
        directionsUrl: "",
        tags: ["Breakfast", "Telangana & South Indian"],
        items: [
          { name: "Masala Dosa", price: "₹150", veg: true, img: "" },
          { name: "Pesarattu Upma", price: "₹160", veg: true, img: "" },
          { name: "Idli Sambar (2 pcs)", price: "₹95", veg: true, img: "" },
          { name: "Irani Chai / Filter Coffee", price: "₹60", veg: true, img: "" },
        ],
      },
      {
        img: "/wonderla/restaurants/chillies.jpg",
        name: "Chillies Restaurant",
        cuisine: "Hyderabadi & Tandoor",
        description:
          "Signature Hyderabadi Dum Biryani, spicy kebabs, and Indo-Chinese favourites in the heart of the park.",
        directions: "Central Plaza near Sky Wheel and Recoil.",
        directionsUrl: "",
        tags: ["Hyderabadi Biryani", "Spicy"],
        items: [
          { name: "Hyderabadi Chicken Dum Biryani", price: "₹330", veg: false, img: "" },
          { name: "Hyderabadi Veg Dum Biryani", price: "₹250", veg: true, img: "" },
          { name: "Apollo Fish / Paneer 65", price: "₹280", veg: false, img: "" },
        ],
      },
      {
        img: "/wonderla/restaurants/galaxy-ac.jpg",
        name: "Galaxy AC Restaurant",
        cuisine: "Veg & Non-Veg Buffet",
        description:
          "Cool air-conditioned buffet restaurant offering 20+ Hyderabadi, North Indian, and Oriental dishes.",
        directions: "Beside Adventures of Chikku in Central Plaza.",
        directionsUrl: "",
        tags: ["Unlimited Buffet", "Air-Conditioned"],
        items: [
          { name: "Unlimited Veg Buffet", price: "₹499", veg: true, img: "" },
          { name: "Unlimited Non-Veg Buffet", price: "₹599", veg: false, img: "" },
        ],
      },
      {
        img: "/wonderla/restaurants/waves.jpg",
        name: "Waves Restaurant",
        cuisine: "Poolside Multi-Cuisine",
        description:
          "Refuel beside the Wave Pool with Hyderabadi biryanis, wok noodles, wraps, and cool mocktails.",
        directions: "Directly overlooking the Water Zone Wave Pool.",
        directionsUrl: "",
        tags: ["Wave Pool View", "Multi-Cuisine"],
        items: [
          { name: "Chicken Fried Rice Combo", price: "₹290", veg: false, img: "" },
          { name: "Veg Biryani Bowl", price: "₹240", veg: true, img: "" },
          { name: "Tandoori Chicken Wrap", price: "₹210", veg: false, img: "" },
        ],
      },
      {
        img: "/wonderla/restaurants/chaat-galli.jpg",
        name: "Food Court",
        cuisine: "Chaats, Burgers & Shakes",
        description:
          "Quick-grab burgers, pizzas, street chaats, popcorn, and chilled ice creams for families on the move.",
        directions: "Between the Land Zone and Water Zone locker bay.",
        directionsUrl: "",
        tags: ["Quick Bites", "Family"],
        items: [
          { name: "Veg Cheese Pizza", price: "₹220", veg: true, img: "" },
          { name: "Pani Puri & Chaat Platter", price: "₹120", veg: true, img: "" },
          { name: "Chocolate Milkshake", price: "₹130", veg: true, img: "" },
        ],
      },
    ],
  },

  /* ===================== WONDERLA BHUBANESWAR ===================== */
  bhubaneswar: {
    location: "Kumbharbasta, Khordha, Bhubaneswar, Odisha",
    rides: [
      {
        img: "",
        title: "Equinox",
        description:
          "Soar 70 feet high on a giant swinging pendulum arm that spins riders full 360 degrees!",
        tags: ["High Thrill", "Pendulum"],
        minHeight: "135 cm",
        directions: "Main Thrill Plaza straight ahead from Entrance Promenade.",
      },
      {
        img: "",
        title: "Spinning Coaster",
        description:
          "Odisha's signature swirling family coaster where individual cars spin freely around every twist and drop!",
        tags: ["High Thrill", "Roller Coaster"],
        minHeight: "120 cm",
        directions: "North Land Zone right beside Equinox.",
      },
      {
        img: "",
        title: "Pirate Ship",
        description:
          "Climb aboard a grand swaying galleon that arcs higher and higher for tummy-tickling zero-G thrills!",
        tags: ["Family Thrill", "Classic"],
        minHeight: "110 cm",
        directions: "Central Land Zone beside Park View Restaurant.",
      },
      {
        img: "",
        title: "Wonder Splash",
        description:
          "Cruise through scenic channels before plunging down a tall water chute for an unforgettable splash!",
        tags: ["Water Ride", "Log Flume"],
        minHeight: "105 cm",
        directions: "Central walkway connecting Land Zone and Water Zone.",
      },
      {
        img: "/wonderla/rides/boomerang.jpg",
        title: "Boomerang",
        description:
          "Plunge through an enclosed slide onto a massive half-pipe wall and whip backwards in a splash!",
        tags: ["Water Thrill", "Half-Pipe"],
        minHeight: "125 cm",
        directions: "East Water Zone slide deck next to Drop Loop.",
      },
      {
        img: "/wonderla/rides/drop-loop.jpg",
        title: "Drop Loop",
        description:
          "High-speed capsule-launch slide shooting riders through an exhilarating inclined water loop!",
        tags: ["Water Thrill", "Vertical Slide"],
        minHeight: "135 cm",
        directions: "Water Zone thrill tower beside Boomerang.",
      },
      {
        img: "/wonderla/rides/harakiri.jpg",
        title: "Harakiri",
        description:
          "Double-drop water raft adventure delivering rush after rush from top to splashdown!",
        tags: ["Water Thrill", "Dual Drop"],
        minHeight: "125 cm",
        directions: "South Water Zone beside Boomerang.",
      },
      {
        img: "/wonderla/rides/lazy-river.jpg",
        title: "Lazy River",
        description:
          "Relax aboard buoyant floats as gentle currents carry you around the lush Bhubaneswar water zone.",
        tags: ["Water Ride", "Relaxing Drift"],
        minHeight: "90 cm",
        directions: "South Water Zone bordering Wave Pool.",
      },
      {
        img: "/wonderla/rides/jungle-lagoon.jpg",
        title: "Jungle Lagoon",
        description:
          "Multi-level water play zone featuring family slides, sprays, and a giant tipping splash bucket!",
        tags: ["Water Ride", "Family Fun"],
        minHeight: "90 cm",
        directions: "Central Water Zone right beside Waves Buffet Restaurant.",
      },
      {
        img: "/wonderla/rides/fun-racers.jpg",
        title: "Fun Racers",
        description:
          "Side-by-side mat slides made for friendly family speed races and big splashes!",
        tags: ["Water Ride", "Racing Slides"],
        minHeight: "110 cm",
        directions: "Water Zone next to Jungle Lagoon.",
      },
      {
        img: "/wonderla/rides/carousel.jpg",
        title: "Carousel",
        description:
          "Joyful musical carousel with colourful horses for younger guests and family memories.",
        tags: ["Kids Ride", "Classic"],
        minHeight: "85 cm",
        directions: "Kids Zone plaza to the left of Central Promenade.",
      },
      {
        img: "/wonderla/rides/mini-express.jpg",
        title: "Mini Express",
        description:
          "All aboard the cheerful Wonderla mini train winding through landscaped gardens!",
        tags: ["Kids Ride", "Toy Train"],
        minHeight: "85 cm",
        directions: "Kids Zone loop beside Carousel.",
      },
      {
        img: "/wonderla/rides/kiddies-wheel.jpg",
        title: "Kiddies Wheel",
        description:
          "Mini giant wheel sized perfectly for kids to enjoy gentle sky views!",
        tags: ["Kids Ride", "Mini Ferris"],
        minHeight: "85 cm",
        directions: "Kids Zone courtyard next to Mini Express.",
      },
      {
        img: "/wonderla/rides/funky-monkey.jpg",
        title: "Funky Monkey",
        description:
          "Safe 5-metre bounce-and-drop freefall tower tailored for young thrill-seekers!",
        tags: ["Kids Ride", "Mini Drop"],
        minHeight: "95 cm",
        directions: "Kids Zone corner beside Kiddies Wheel.",
      },
      {
        img: "",
        title: "Wonderla Bamba",
        description:
          "High-speed undulating wave coaster featuring sudden drops, clockwise spins, and bursts of speed!",
        tags: ["High Thrill", "Land Ride"],
        minHeight: "120 cm",
        directions: "Land Thrill Zone beside Spinning Coaster.",
      },
      {
        img: "",
        title: "Wavy & Vertical Fall",
        description:
          "Multi-story high-speed freefall water slides sending you straight into a splash lane!",
        tags: ["Water Thrill", "Vertical Slide"],
        minHeight: "130 cm",
        directions: "East Water Zone high-slide tower beside Drop Loop.",
      },
      {
        img: "",
        title: "Rainbow Loooops",
        description:
          "Vibrant twisting rainbow tunnel slides designed for high-velocity water thrills!",
        tags: ["Water Thrill", "Looping Slides"],
        minHeight: "120 cm",
        directions: "Water Zone beside Wavy & Vertical Fall.",
      },
      {
        img: "",
        title: "Bullet & Screw",
        description:
          "High-speed enclosed looping water tubes engineered for dizzying turns and maximum velocity!",
        tags: ["Water Thrill", "Tube Slides"],
        minHeight: "125 cm",
        directions: "Water Zone slide cluster near Boomerang.",
      },
      {
        img: "",
        title: "Drop & Tornado",
        description:
          "High-intensity tunnel slides dropping you through a whirlwind maze of sudden twists!",
        tags: ["Water Thrill", "Tornado Slide"],
        minHeight: "125 cm",
        directions: "East Water Zone next to Bullet & Screw.",
      },
      {
        img: "",
        title: "Mammoth",
        description:
          "Wide multi-person family raft water slide packed with curvy, looping drops!",
        tags: ["Water Ride", "Family Raft"],
        minHeight: "110 cm",
        directions: "South Water Zone beside Harakiri.",
      },
    ],
    events: [
      {
        img: "",
        time: "12:30 PM",
        title: "Welcome Mascot Dance",
        description:
          "Kick off your day with Chikku and live performers at Wonderla Bhubaneswar Entry Plaza.",
        tags: ["Live Show", "Family"],
      },
      {
        img: "",
        time: "03:00 PM",
        title: "Rain Disco Pool Party",
        description:
          "Groove to Odia, Bollywood, and party hits under choreographed laser lights and rain showers!",
        tags: ["DJ Party", "Water Zone"],
      },
      {
        img: "",
        time: "05:30 PM",
        title: "Sunset Fountain & Music Finale",
        description:
          "Vibrant musical gathering and mascot photo parade before closing.",
        tags: ["Parade", "Evening"],
      },
    ],
    liveWaitTimes: [
      { img: "", title: "Spinning Coaster", description: "Swirling signature coaster.", time: 20 },
      { img: "", title: "Equinox", description: "360-degree giant pendulum.", time: 18 },
      { img: "/wonderla/rides/drop-loop.jpg", title: "Drop Loop", description: "High-speed capsule water loop.", time: 22 },
      { img: "/wonderla/rides/boomerang.jpg", title: "Boomerang", description: "Half-pipe water thrill slide.", time: 15 },
      { img: "/wonderla/rides/jungle-lagoon.jpg", title: "Jungle Lagoon", description: "Water treehouse & bucket splash.", time: 10 },
      { img: "/wonderla/rides/carousel.jpg", title: "Carousel", description: "Kids merry-go-round.", time: 3 },
    ],
    waveRainDance: SHARED_WAVE_RAIN,
    maintenanceLog: [
      { ride: "Spinning Coaster", lastService: "12/10/2026", checks: "7" },
      { ride: "Equinox", lastService: "12/10/2026", checks: "6" },
      { ride: "Drop Loop", lastService: "11/10/2026", checks: "5" },
      { ride: "Boomerang", lastService: "11/10/2026", checks: "5" },
      { ride: "Pirate Ship", lastService: "12/10/2026", checks: "5" },
      { ride: "Carousel", lastService: "12/10/2026", checks: "4" },
    ],
    zones: [
      {
        name: "Land & Thrill Zone",
        description:
          "Home to Spinning Coaster, Equinox, and Pirate Ship along Bhubaneswar's grand avenue.",
      },
      {
        name: "Water Zone",
        description:
          "Wave Pool, Rain Disco, Wonder Splash, Drop Loop, Boomerang, Harakiri, Jungle Lagoon, and Lazy River.",
      },
      {
        name: "Kids Zone",
        description:
          "Carousel, Mini Express, Kiddies Wheel, and Funky Monkey in a shaded family courtyard.",
      },
    ],
    places: [
      makePlace("bhubaneswar", "Entrance / Exit", "Entrance", 20, 30, "Kumbharbasta main entrance plaza, EZ Pay desks, and ticket counters."),
      makePlace("bhubaneswar", "Spinning Coaster", "Ride", 45, 20, "North Land Zone headline coaster — walk straight past Central Plaza."),
      makePlace("bhubaneswar", "Equinox", "Ride", 62, 24, "High-Thrill plaza immediately east of Spinning Coaster."),
      makePlace("bhubaneswar", "Pirate Ship", "Family ride", 34, 34, "Central Land Promenade near Park View Restaurant."),
      makePlace("bhubaneswar", "Carousel", "Kids ride", 26, 46, "Kids Zone garden plaza west of Central Promenade."),
      makePlace("bhubaneswar", "Mini Express", "Kids ride", 22, 54, "Kids Zone train station beside Carousel."),
      makePlace("bhubaneswar", "Wave Pool", "Water ride", 54, 58, "Main Water Zone hub right next to Waves Buffet Restaurant."),
      makePlace("bhubaneswar", "Rain Disco", "Water ride", 44, 62, "Indoor music & rain arena beside Wave Pool."),
      makePlace("bhubaneswar", "Drop Loop", "Water ride", 70, 50, "East Water Zone slide tower."),
      makePlace("bhubaneswar", "Boomerang", "Water ride", 74, 60, "Next to Drop Loop in the Water Thrill cluster."),
      makePlace("bhubaneswar", "Jungle Lagoon", "Water ride", 60, 72, "Family splash fort south of Wave Pool."),
      makePlace("bhubaneswar", "Mo Odia", "Dining", 40, 42, "Authentic Odisha cuisine restaurant at Central Dining Plaza."),
      makePlace("bhubaneswar", "Waves Buffet Restaurant", "Dining", 50, 50, "Waterfront buffet dining overlooking the Wave Pool."),
      makePlace("bhubaneswar", "First Aid", "Facility", 38, 36, "Central First Aid & guest care room near locker plaza."),
    ],
    dining: [
      {
        img: "/wonderla/restaurants/waves.jpg",
        name: "Waves Buffet Restaurant",
        cuisine: "Veg & Non-Veg Buffet",
        description:
          "Air-conditioned flagship buffet overlooking the Water Zone with 20+ Indian, Odia, and continental dishes.",
        directions: "Central Water Zone promenade next to Wave Pool.",
        directionsUrl: "",
        tags: ["Unlimited Buffet", "Wave Pool View"],
        items: [
          { name: "Unlimited Veg Buffet", price: "₹499", veg: true, img: "" },
          { name: "Unlimited Non-Veg Buffet", price: "₹599", veg: false, img: "" },
        ],
      },
      {
        img: "",
        name: "Mo Odia",
        cuisine: "Authentic Odia Cuisine",
        description:
          "Celebrate Odisha's rich flavours with Dalma, Kanika Pulao, Mutton Kassa, Dahibara Aloodum, and Chhena Poda!",
        directions: "Central Dining Plaza opposite Pirate Ship.",
        directionsUrl: "",
        tags: ["Odia Specials", "Local Favourite"],
        items: [
          { name: "Odia Veg Thali (Dalma & Rice)", price: "₹240", veg: true, img: "" },
          { name: "Cuttack Dahibara Aloodum", price: "₹120", veg: true, img: "" },
          { name: "Odia Chicken Kassa & Pulao", price: "₹310", veg: false, img: "" },
          { name: "Chhena Poda", price: "₹95", veg: true, img: "" },
        ],
      },
      {
        img: "/wonderla/restaurants/park-view.jpg",
        name: "Park View Restaurant",
        cuisine: "Breakfast & South Indian",
        description:
          "Warm idlis, masala dosas, poori bhaji, and fresh coffee right near the main entrance.",
        directions: "Main Entrance Plaza overlooking the front park gardens.",
        directionsUrl: "",
        tags: ["Breakfast", "Quick Service"],
        items: [
          { name: "Masala Dosa", price: "₹145", veg: true, img: "" },
          { name: "Idli Vada Combo", price: "₹110", veg: true, img: "" },
          { name: "Poori Aloo Curry", price: "₹130", veg: true, img: "" },
        ],
      },
      {
        img: "/wonderla/restaurants/smoke-grill.jpg",
        name: "Smoke & Grill",
        cuisine: "Tandoor & BBQ",
        description:
          "Freshly skewered clay-oven kebabs, tandoori chicken, and shawarma wraps served piping hot.",
        directions: "Food Court Arcade between Land and Water Zones.",
        directionsUrl: "",
        tags: ["BBQ", "Tandoor"],
        items: [
          { name: "Tandoori Chicken Tikka", price: "₹260", veg: false, img: "" },
          { name: "Paneer Tikka Roll", price: "₹180", veg: true, img: "" },
          { name: "Chicken Shawarma", price: "₹180", veg: false, img: "" },
        ],
      },
      {
        img: "",
        name: "Mambo Italiano",
        cuisine: "Pizzas & Pastas",
        description:
          "Hand-tossed stone-baked pizzas, creamy penne pastas, and garlic bread loved by kids and teens!",
        directions: "Central Food Court near Kids Zone.",
        directionsUrl: "",
        tags: ["Italian", "Family Favourite"],
        items: [
          { name: "Margherita Pizza", price: "₹220", veg: true, img: "" },
          { name: "Creamy Alfredo Pasta", price: "₹230", veg: true, img: "" },
          { name: "BBQ Chicken Pizza", price: "₹280", veg: false, img: "" },
        ],
      },
      {
        img: "",
        name: "Asian Wok",
        cuisine: "Pan-Asian & Oriental",
        description:
          "Sizzling wok-tossed Hakka noodles, chilli paneer, dim sums, and Manchurian bowls.",
        directions: "Central Food Court beside Mambo Italiano.",
        directionsUrl: "",
        tags: ["Chinese", "Wok Bowls"],
        items: [
          { name: "Veg Hakka Noodles & Manchurian", price: "₹230", veg: true, img: "" },
          { name: "Chilli Chicken Fried Rice", price: "₹280", veg: false, img: "" },
          { name: "Steamed Veg Momos", price: "₹140", veg: true, img: "" },
        ],
      },
      {
        img: "/wonderla/restaurants/chaat-galli.jpg",
        name: "Chaat Galli",
        cuisine: "Street Food & Chaats",
        description:
          "Tangy gupchup, papdi chaat, pav bhaji, and masala chai for the perfect afternoon break.",
        directions: "Entrance Food Court Promenade.",
        directionsUrl: "",
        tags: ["Chaat", "Snacks"],
        items: [
          { name: "Gupchup / Pani Puri", price: "₹80", veg: true, img: "" },
          { name: "Papdi Chaat", price: "₹100", veg: true, img: "" },
          { name: "Butter Pav Bhaji", price: "₹130", veg: true, img: "" },
        ],
      },
    ],
  },

  /* ===================== WONDERLA CHENNAI ===================== */
  chennai: {
    location: "Illalur Village, Thiruporur, OMR, Chennai, Tamil Nadu",
    rides: [
      {
        img: "",
        title: "Tanjora",
        description:
          "India's first Bolliger & Mabillard (B&M) Inverted Roller Coaster — feet dangling through massive inversions inspired by Chola grandeur!",
        tags: ["India's 1st B&M", "High Thrill", "Signature"],
        minHeight: "140 cm",
        directions: "Follow the OMR Grand Promenade straight to the towering Tanjora coaster plaza.",
      },
      {
        img: "",
        title: "Sky Wheel",
        description:
          "Wonderla Chennai's iconic giant Ferris wheel mounted atop a 50-metre landmark building with coastal OMR skyline views!",
        tags: ["Iconic", "50m Elevated", "Family Thrill"],
        minHeight: "100 cm",
        directions: "Central landmark tower right beside Maverick and Freestyler.",
      },
      {
        img: "",
        title: "Maverick",
        description:
          "Extreme 360-degree multi-axis flipping ride that keeps riders spinning and inverting mid-air!",
        tags: ["High Thrill", "360 Flips"],
        minHeight: "135 cm",
        directions: "East Thrill Zone just inside the Grand Entrance Boulevard.",
      },
      {
        img: "",
        title: "G-Fall",
        description:
          "High-G adrenaline drop tower plunging riders from the Chennai skyline in seconds!",
        tags: ["High Thrill", "Freefall"],
        minHeight: "135 cm",
        directions: "High-Thrill Zone right between Maverick and Freestyler.",
      },
      {
        img: "",
        title: "Freestyler",
        description:
          "Swinging, soaring thrill ride that lifts and flips riders with exhilarating airtime!",
        tags: ["High Thrill", "Pendulum"],
        minHeight: "135 cm",
        directions: "Central Thrill Plaza beside Sky Wheel.",
      },
      {
        img: "",
        title: "Drop Zone",
        description:
          "Climb smoothly to the top before a sudden heart-stopping drop back to earth!",
        tags: ["High Thrill", "Drop Tower"],
        minHeight: "135 cm",
        directions: "West Land Zone adjacent to Freestyler.",
      },
      {
        img: "",
        title: "Spin Mill",
        description:
          "Rapid swirling thrill wheel combining sweeping arcs and high-speed centrifugal spins!",
        tags: ["High Thrill", "Spinning"],
        minHeight: "130 cm",
        directions: "North-West Thrill Avenue next to Techno Jump.",
      },
      {
        img: "",
        title: "Techno Jump",
        description:
          "Music-synced hydraulic bouncing spinner delivering non-stop airborne hops!",
        tags: ["High Thrill", "Bounce Spinner"],
        minHeight: "125 cm",
        directions: "North-West Land Zone past Drop Zone.",
      },
      {
        img: "",
        title: "Crazy Cars",
        description:
          "Spacious indoor bumper-car track built for family giggles and friendly collisions!",
        tags: ["Family Ride", "Indoor"],
        minHeight: "105 cm",
        directions: "West Promenade near First Aid and Kids Zone.",
      },
      {
        img: "/wonderla/rides/drop-loop.jpg",
        title: "Drop Loop",
        description:
          "Launch from a sky-high trapdoor capsule and rocket around an inclined 360-degree water loop!",
        tags: ["Water Thrill", "Vertical Slide"],
        minHeight: "135 cm",
        directions: "South-West Water Zone past Rain Disco.",
      },
      {
        img: "/wonderla/rides/boomerang.jpg",
        title: "Boomerang",
        description:
          "Plunge out of a closed slide onto a giant half-pipe wall and swoop backwards with a big splash!",
        tags: ["Water Thrill", "Half-Pipe"],
        minHeight: "125 cm",
        directions: "Water Zone thrill tower beside Drop Loop.",
      },
      {
        img: "/wonderla/rides/lazy-river.jpg",
        title: "Lazy River",
        description:
          "Kick back on colourful float tubes and drift gently through Chennai's tropical water oasis.",
        tags: ["Water Ride", "Relaxing Drift"],
        minHeight: "90 cm",
        directions: "South Water Zone circling beside Wave Pool.",
      },
      {
        img: "/wonderla/rides/carousel.jpg",
        title: "Carousel",
        description:
          "Brightly painted classic merry-go-round for younger children and family snapshots.",
        tags: ["Kids Ride", "Classic"],
        minHeight: "85 cm",
        directions: "Kids Zone plaza beside Crazy Cars.",
      },
      {
        img: "/wonderla/rides/kiddies-wheel.jpg",
        title: "Kiddies Wheel",
        description:
          "Miniature giant wheel letting kids enjoy Wonderla Chennai's skyline at a gentle pace!",
        tags: ["Kids Ride", "Mini Ferris"],
        minHeight: "85 cm",
        directions: "Kids Zone right beside Carousel.",
      },
      {
        img: "",
        title: "Drift Race",
        description:
          "High-energy competitive land adventure mimicking sharp drift-car racing turns!",
        tags: ["High Thrill", "Racing"],
        minHeight: "120 cm",
        directions: "Land Thrill Zone near Maverick and Spin Mill.",
      },
      {
        img: "",
        title: "Surf's Up",
        description:
          "Dynamic wave-surfing land thrill ride rocking and spinning across sweeping tracks!",
        tags: ["High Thrill", "Surf Theme"],
        minHeight: "125 cm",
        directions: "Land Zone adjacent to Drift Race.",
      },
      {
        img: "",
        title: "Tornado",
        description:
          "Zoom down a twisting high-intensity maze of 4 enclosed water tunnels!",
        tags: ["Water Thrill", "4-Tunnel Maze"],
        minHeight: "125 cm",
        directions: "South-West Water Zone next to Drop Loop.",
      },
      {
        img: "",
        title: "Rainbow Loooops",
        description:
          "Multi-lane vibrant rainbow water slides built for racing friends to the splash pool!",
        tags: ["Water Thrill", "Racing Slides"],
        minHeight: "120 cm",
        directions: "Water Zone tower beside Tornado.",
      },
      {
        img: "",
        title: "Fusion Slide",
        description:
          "Snaky enclosed water wormhole wrapped in dynamic kaleidoscopic light effects!",
        tags: ["Water Thrill", "Light Effects"],
        minHeight: "120 cm",
        directions: "Water Zone next to Rainbow Loooops.",
      },
      {
        img: "",
        title: "Crazy Mill",
        description:
          "Spinning family-friendly mill ride crafted for non-stop giggles with kids!",
        tags: ["Kids Ride", "Family Fun"],
        minHeight: "95 cm",
        directions: "Kids Zone beside Crazy Cars.",
      },
      {
        img: "",
        title: "Kite Flyer",
        description:
          "Soar belly-down like a gliding kite — a thrilling yet gentle flight adventure for kids & families!",
        tags: ["Kids Ride", "Flying"],
        minHeight: "100 cm",
        directions: "Kids & Family Zone next to Crazy Mill.",
      },
      {
        img: "",
        title: "Sky Rail",
        description:
          "Elevated monorail adventure gliding above Wonderla Chennai with scenic bird's-eye park views!",
        tags: ["Family Ride", "Scenic Views"],
        minHeight: "90 cm",
        directions: "Central Plaza elevated boarding station near Sky Wheel.",
      },
    ],
    events: [
      {
        img: "",
        time: "12:00 PM",
        title: "Tanjora Plaza Welcome Beats",
        description:
          "High-energy percussion and Chikku mascot greeting at Wonderla Chennai Grand Plaza.",
        tags: ["Live Show", "Family"],
      },
      {
        img: "",
        time: "03:30 PM",
        title: "Rain Disco Kuthu & DJ Party",
        description:
          "Dance under warm tropical showers to chart-topping Tamil, Bollywood, and EDM mixes!",
        tags: ["DJ Party", "Water Zone"],
      },
      {
        img: "",
        time: "06:00 PM",
        title: "Sky Wheel Illumination & Parade",
        description:
          "Watch the 50m Sky Wheel light up the OMR night sky alongside the festive evening parade.",
        tags: ["Evening Show", "Parade"],
      },
    ],
    liveWaitTimes: [
      { img: "", title: "Tanjora", description: "India's 1st B&M inverted coaster.", time: 35 },
      { img: "", title: "Sky Wheel", description: "50m elevated giant Ferris wheel.", time: 20 },
      { img: "", title: "Maverick", description: "360-degree flipping thrill ride.", time: 20 },
      { img: "", title: "G-Fall", description: "High-G freefall tower.", time: 18 },
      { img: "/wonderla/rides/drop-loop.jpg", title: "Drop Loop", description: "Capsule-launch water loop.", time: 22 },
      { img: "/wonderla/rides/boomerang.jpg", title: "Boomerang", description: "Half-pipe water thrill slide.", time: 15 },
      { img: "/wonderla/rides/carousel.jpg", title: "Carousel", description: "Kids classic merry-go-round.", time: 4 },
    ],
    waveRainDance: SHARED_WAVE_RAIN,
    maintenanceLog: [
      { ride: "Tanjora", lastService: "12/10/2026", checks: "8" },
      { ride: "Sky Wheel", lastService: "12/10/2026", checks: "7" },
      { ride: "Maverick", lastService: "12/10/2026", checks: "6" },
      { ride: "G-Fall", lastService: "11/10/2026", checks: "6" },
      { ride: "Drop Loop", lastService: "12/10/2026", checks: "5" },
      { ride: "Boomerang", lastService: "11/10/2026", checks: "5" },
    ],
    zones: [
      {
        name: "Tanjora & High-Thrill Zone",
        description:
          "Headlined by Tanjora (India's 1st B&M coaster), Sky Wheel, Maverick, G-Fall, Freestyler, and Drop Zone.",
      },
      {
        name: "Water Zone",
        description:
          "Wave Pool, Rain Disco, Drop Loop, Boomerang, and Lazy River for coastal Chennai cool-downs.",
      },
      {
        name: "Kids & Family Zone",
        description:
          "Crazy Cars, Carousel, Kiddies Wheel, and shaded family walkways.",
      },
    ],
    places: [
      makePlace("chennai", "Entrance / Exit", "Entrance", 83, 46, "OMR Illalur main gate, ticketing plaza, and EZ Pay wristband booths."),
      makePlace("chennai", "Tanjora", "Ride", 62, 18, "Signature B&M inverted coaster north of the Grand Entrance Promenade."),
      makePlace("chennai", "Maverick", "Ride", 67, 27, "East Thrill Zone just past the entrance arcade."),
      makePlace("chennai", "G-Fall", "Ride", 56, 33, "High-Thrill Zone between Maverick and Freestyler."),
      makePlace("chennai", "Freestyler", "Ride", 49, 31, "Central Thrill Plaza next to Sky Wheel."),
      makePlace("chennai", "Sky Wheel", "Ride", 45, 33, "50m elevated landmark wheel at the heart of Wonderla Chennai."),
      makePlace("chennai", "Drop Zone", "Ride", 36, 28, "West Land Thrill Zone past Sky Wheel."),
      makePlace("chennai", "Techno Jump", "Ride", 31, 10, "North-West Land Zone thrill corner."),
      makePlace("chennai", "Crazy Cars", "Family ride", 27, 39, "Indoor bumper-car hall near Kids Zone."),
      makePlace("chennai", "Wave Pool", "Water ride", 45, 60, "Main Water Zone hub directly south of Sky Wheel."),
      makePlace("chennai", "Rain Disco", "Water ride", 28, 54, "Indoor DJ rain dance arena west of Wave Pool."),
      makePlace("chennai", "Drop Loop", "Water ride", 14, 63, "South-West Water Zone high-slide tower."),
      makePlace("chennai", "Galaxy Buffet Restaurant", "Dining", 64, 42, "Air-conditioned buffet hall near Entrance Promenade."),
      makePlace("chennai", "Poriyal Restaurant", "Dining", 54, 48, "Authentic Tamil Nadu dining hall between Land and Water Zones."),
      makePlace("chennai", "First Aid", "Facility", 31, 44, "Central First Aid & guest care clinic near Crazy Cars."),
    ],
    dining: [
      {
        img: "/wonderla/restaurants/galaxy-ac.jpg",
        name: "Galaxy Buffet Restaurant",
        cuisine: "Veg & Non-Veg Buffet",
        description:
          "Spacious air-conditioned buffet restaurant serving 20+ Tamil, South Indian, North Indian, and Oriental dishes.",
        directions: "Along the Grand Entrance Promenade near Maverick.",
        directionsUrl: "",
        tags: ["Unlimited Buffet", "Air-Conditioned"],
        items: [
          { name: "Unlimited Veg Buffet", price: "₹499", veg: true, img: "" },
          { name: "Unlimited Non-Veg Buffet", price: "₹599", veg: false, img: "" },
        ],
      },
      {
        img: "",
        name: "Poriyal Restaurant",
        cuisine: "Authentic Tamil Nadu Cuisine",
        description:
          "Celebrate Chennai's beloved flavours — Chettinad curries, hot Pongal, crispy dosas, kothu parotta, and degree filter coffee!",
        directions: "Central Plaza between Sky Wheel and Water Zone.",
        directionsUrl: "",
        tags: ["Tamil Specials", "Filter Coffee"],
        items: [
          { name: "Chennai Mini Tiffin & Filter Coffee", price: "₹180", veg: true, img: "" },
          { name: "Chettinad Chicken Biryani", price: "₹320", veg: false, img: "" },
          { name: "Madurai Veg Kothu Parotta", price: "₹210", veg: true, img: "" },
          { name: "Ghee Roast Dosa", price: "₹160", veg: true, img: "" },
        ],
      },
      {
        img: "/wonderla/restaurants/waves.jpg",
        name: "Waves Restaurant",
        cuisine: "Poolside Multi-Cuisine",
        description:
          "Poolside dining right beside Wonderla Chennai's Wave Pool serving biryanis, wok noodles, and chilled coolers.",
        directions: "Water Zone deck directly overlooking Wave Pool.",
        directionsUrl: "",
        tags: ["Wave Pool View", "Multi-Cuisine"],
        items: [
          { name: "Chicken 65 & Fried Rice", price: "₹300", veg: false, img: "" },
          { name: "Veg Biryani Bowl", price: "₹240", veg: true, img: "" },
          { name: "Tender Coconut Cooler", price: "₹90", veg: true, img: "" },
        ],
      },
      {
        img: "/wonderla/restaurants/chaat-galli.jpg",
        name: "Food Court",
        cuisine: "Snacks, Pizzas & Desserts",
        description:
          "Quick-serve pizzas, burgers, chaats, popcorn, and ice creams for fast pit-stops between thrill rides.",
        directions: "Near Crazy Cars and the Central Locker Bay.",
        directionsUrl: "",
        tags: ["Quick Bites", "Family"],
        items: [
          { name: "Cheese Burst Veg Pizza", price: "₹230", veg: true, img: "" },
          { name: "Crispy Chicken Strips", price: "₹220", veg: false, img: "" },
          { name: "Masala Sundal & Chaat", price: "₹95", veg: true, img: "" },
        ],
      },
      {
        img: "/wonderla/restaurants/chillies.jpg",
        name: "Biryani Zone",
        cuisine: "Dindigul, Ambur & Dum Biryani",
        description:
          "Dedicated biryani counter serving authentic Dindigul Seeraga Samba, Ambur, and Hyderabadi Dum Biryanis with raita & salna!",
        directions: "Central Food Court Plaza beside Poriyal Restaurant.",
        directionsUrl: "",
        tags: ["Biryani Specials", "Tamil & Hyderabadi"],
        items: [
          { name: "Dindigul Chicken Biryani", price: "₹320", veg: false, img: "" },
          { name: "Ambur Mutton Biryani", price: "₹380", veg: false, img: "" },
          { name: "Hyderabadi Veg Dum Biryani", price: "₹240", veg: true, img: "" },
        ],
      },
    ],
  },
};

export function createDefaultParkConfig(
  name: string,
  location = "",
  slug?: string
): ParkConfig {
  const _slug = slug || slugify(name);
  const preset = PARK_PRESETS[_slug] || PARK_PRESETS.bengaluru;
  const coords = PARK_COORDINATES[_slug] || PARK_COORDINATES.bengaluru;

  return {
    slug: _slug,
    name,
    location: location || preset.location,
    openTime: "11:00 AM",
    closeTime: "6:00 PM",
    active: true,
    logoUrl: "/wonderla/logo.png",
    heroImageUrl: PARK_LANDING_HERO[_slug] || "",
    showShortestWait: false,
    showUpNext: false,
    landingIcons: { ...DEFAULT_LANDING_ICONS },

    rides: preset.rides.map((r) => ({ ...r, tags: r.tags ? [...r.tags] : [] })),
    events: preset.events.map((e) => ({ ...e, tags: e.tags ? [...e.tags] : [] })),
    liveWaitTimes: preset.liveWaitTimes.map((w) => ({ ...w })),
    waveRainDance: preset.waveRainDance.map((w) => ({
      ...w,
      timeSlot: [...w.timeSlot],
    })),
    safetyHygiene: SHARED_SAFETY_HYGIENE.map((s) => ({ ...s })),
    maintenanceLog: preset.maintenanceLog.map((m) => ({ ...m })),

    parkMap: {
      img: PARK_HERO[_slug] || "",
      description: `Explore ${name} with live GPS walking routes, filterable ride & dining pins, and step-by-step directions.`,
      centerLat: coords.lat,
      centerLng: coords.lng,
      zones: preset.zones.map((z) => ({ ...z })),
      places: preset.places.map((p) => ({ ...p })),
    },

    dining: preset.dining.map((d) => ({
      ...d,
      tags: d.tags ? [...d.tags] : [],
      items: d.items.map((it) => ({ ...it })),
    })),

    rideGuidelines: SHARED_GUIDELINES.map((g) => ({ ...g })),
    updatedAt: new Date().toISOString(),
  };
}

/** Empty starting content for parks added in the admin; seeded legacy parks keep their sample data. */
export function createBlankParkConfig(name: string, location = "", slug?: string): ParkConfig {
  const parkSlug = slug || slugify(name);
  return {
    slug: parkSlug,
    name,
    location,
    openTime: "11:00 AM",
    closeTime: "6:00 PM",
    active: true,
    logoUrl: "/wonderla/logo.png",
    showShortestWait: false,
    showUpNext: false,
    landingIcons: { ...DEFAULT_LANDING_ICONS },
    rides: [],
    events: [],
    liveWaitTimes: [],
    waveRainDance: [],
    safetyHygiene: [],
    maintenanceLog: [],
    parkMap: { img: "", description: "", zones: [], places: [] },
    dining: [],
    rideGuidelines: [],
    updatedAt: new Date().toISOString(),
  };
}

export const SEED_PARKS: Array<{ name: string; location: string; slug: string }> = [
  { name: "Wonderla Bengaluru", location: PARK_PRESETS.bengaluru.location, slug: "bengaluru" },
  { name: "Wonderla Kochi", location: PARK_PRESETS.kochi.location, slug: "kochi" },
  { name: "Wonderla Hyderabad", location: PARK_PRESETS.hyderabad.location, slug: "hyderabad" },
  { name: "Wonderla Bhubaneswar", location: PARK_PRESETS.bhubaneswar.location, slug: "bhubaneswar" },
  { name: "Wonderla Chennai", location: PARK_PRESETS.chennai.location, slug: "chennai" },
];

export { slugify };
