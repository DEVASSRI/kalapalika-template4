/* Site settings */
window.DEH_CONFIG = {
  whatsappNumber: "918297666451", // country code first, digits only
  instagramUrl: "https://www.instagram.com/vayananjali/",
  email: "houseofkalapalika@gmail.com",

  // When your payment provider is ready (Razorpay, Shopify, Cashfree...),
  // complete startCheckout() in js/main.js and set this to true.
  checkoutEnabled: false,
};

/* Ingredients film on the Honey & Oats page: to use real footage, export one
   numbered image sequence (about 330 frames) and set enabled to true. */
window.DEH_STORY_FRAMES = {
  enabled: false,
  desktop: { path: "assets/frames/desktop/frame_", count: 330, digits: 4, ext: "webp" },
  mobile:  { path: "assets/frames/mobile/frame_",  count: 330, digits: 4, ext: "webp" },
};
