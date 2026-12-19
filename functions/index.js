const {onCall, HttpsError} = require("firebase-functions/v2/https");
const {defineSecret} = require("firebase-functions/params");
const OpenAI = require("openai");

const openAiKey = defineSecret("OPENAI_API_KEY");
const googlePlacesKey = defineSecret("GOOGLE_PLACES_API_KEY");
const region = "asia-southeast1";

function requireAuth(request) {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Sign in before using this service.");
  }
}

function text(value, maximum = 4000) {
  return typeof value === "string" ? value.trim().slice(0, maximum) : "";
}

exports.coachChat = onCall(
  {region, timeoutSeconds: 90, secrets: [openAiKey]},
  async (request) => {
    requireAuth(request);
    const question = text(request.data?.question, 1000);
    const localAnalysis = text(request.data?.localAnalysis, 6000);
    const conversation = Array.isArray(request.data?.conversation)
      ? request.data.conversation.slice(-8).map((item) => ({
          role: item?.role === "assistant" ? "assistant" : "user",
          text: text(item?.text, 800),
        }))
      : [];
    if (!question) {
      throw new HttpsError("invalid-argument", "Question is required.");
    }

    const history = conversation
      .map((item) => `${item.role.toUpperCase()}: ${item.text}`)
      .join("\n");
    const client = new OpenAI({
      apiKey: openAiKey.value(),
      timeout: 70000,
      maxRetries: 0,
    });
    let response;
    try {
      response = await client.responses.create({
        model: "gpt-5-mini",
        store: false,
        reasoning: {effort: "low"},
        max_output_tokens: 500,
        instructions:
          "You are RunMate Coach, a concise supportive running assistant. " +
          "Answer the user's current question directly and in the same language. " +
          "RunMate verified data is supplemental context: use it only when it is " +
          "relevant, and never replace an unrelated answer with a run summary. " +
          "If the user asks where to run but gives no city, state, or current " +
          "location, ask for that location. Do not invent live place ratings or " +
          "exact addresses; suggest using RunMate's Running Places page for live " +
          "results. Never invent distance, pace, cadence, calories, steps, goals, " +
          "or readiness. Explain that estimates are estimates. Do not diagnose " +
          "injury or prescribe medical treatment; advise professional help for " +
          "pain or danger signs.",
        input:
          `USER QUESTION:\n${question}\n\n` +
          `RECENT CONVERSATION:\n${history || "None"}\n\n` +
          `RUNMATE VERIFIED DATA (use only if relevant):\n` +
          `${localAnalysis || "No saved run data."}`,
      });
    } catch (error) {
      console.error("OpenAI request failed", {
        name: error?.name,
        status: error?.status,
        code: error?.code,
        message: error?.message,
      });
      throw new HttpsError(
        "unavailable",
        "The cloud AI Coach is temporarily unavailable. Please try again.",
      );
    }
    const reply = text(response.output_text, 5000);
    if (!reply) throw new HttpsError("internal", "AI returned an empty reply.");
    return {reply, source: "openai"};
  },
);

exports.searchRunningPlaces = onCall(
  {region, timeoutSeconds: 30, secrets: [googlePlacesKey]},
  async (request) => {
    requireAuth(request);
    const query = text(request.data?.query, 200);
    if (query.length < 2) {
      throw new HttpsError("invalid-argument", "Enter a location or place name.");
    }
    const latitude = Number(request.data?.latitude);
    const longitude = Number(request.data?.longitude);
    const body = {
      // A natural-language Text Search returns a broader mix of parks and
      // running tracks than concatenating several keywords.
      textQuery: `${query}, Malaysia parks and jogging tracks for running`,
      pageSize: 20,
      languageCode: "en",
      regionCode: "MY",
    };
    if (Number.isFinite(latitude) && Number.isFinite(longitude)) {
      body.locationBias = {
        circle: {center: {latitude, longitude}, radius: 50000},
      };
    }
    const response = await fetch(
      "https://places.googleapis.com/v1/places:searchText",
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "X-Goog-Api-Key": googlePlacesKey.value(),
          "X-Goog-FieldMask": [
            "places.id",
            "places.displayName",
            "places.formattedAddress",
            "places.rating",
            "places.userRatingCount",
            "places.location",
            "places.googleMapsUri",
          ].join(","),
        },
        body: JSON.stringify(body),
      },
    );
    if (!response.ok) {
      const detail = await response.text();
      console.error("Google Places error", response.status, detail);
      throw new HttpsError("unavailable", "Google Places search is unavailable.");
    }
    const payload = await response.json();
    const places = Array.isArray(payload.places) ? payload.places : [];
    const seenIds = new Set();
    const results = places
      .map((place) => ({
        id: text(place.id, 200),
        name: text(place.displayName?.text, 300),
        address: text(place.formattedAddress, 500),
        rating: Number(place.rating) || 0,
        ratingCount: Number(place.userRatingCount) || 0,
        latitude: Number(place.location?.latitude) || 0,
        longitude: Number(place.location?.longitude) || 0,
        googleMapsUri: text(place.googleMapsUri, 1000),
      }))
      .filter((place) => {
        if (!place.id || !place.name || seenIds.has(place.id)) return false;
        if (place.latitude === 0 && place.longitude === 0) return false;
        seenIds.add(place.id);
        return true;
      });
    return {
      source: "google_places",
      places: results,
    };
  },
);
