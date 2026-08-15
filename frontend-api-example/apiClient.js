/**
 * ResQVision — Frontend API Client Example
 * =========================================
 * Clean, lightweight fetch client for React/Web frontends.
 * Communicates ONLY with the FastAPI backend.
 * NO database credentials or service-role keys are exposed here.
 */

const API_BASE_URL = process.env.REACT_APP_API_BASE_URL 
  || process.env.VITE_API_BASE_URL 
  || 'http://localhost:8000/api/v1';

/**
 * Generic helper for API fetch requests with error handling
 */
async function fetchAPI(endpoint, options = {}) {
  const url = `${API_BASE_URL}${endpoint}`;
  try {
    const response = await fetch(url, {
      headers: {
        'Accept': 'application/json',
        ...options.headers,
      },
      ...options,
    });

    if (!response.ok) {
      const errorBody = await response.json().catch(() => ({}));
      const error = new Error(errorBody.detail || `HTTP Error ${response.status}`);
      error.status = response.status;
      error.detail = errorBody.detail;
      throw error;
    }

    return await response.json();
  } catch (err) {
    console.error(`[ResQVision API Error] ${endpoint}:`, err.message);
    throw err;
  }
}

/**
 * ResQVision API Methods
 */
export const resqvisionApi = {
  /**
   * Check backend health status
   */
  async getHealth() {
    const baseUrl = API_BASE_URL.replace('/api/v1', '');
    const res = await fetch(`${baseUrl}/health`);
    return res.json();
  },

  /**
   * 1. GET /events — List all disaster events
   */
  async getEvents() {
    return fetchAPI('/events');
  },

  /**
   * 2. GET /events/{event_id} — Get details for a single event
   */
  async getEventById(eventId) {
    return fetchAPI(`/events/${eventId}`);
  },

  /**
   * 3. GET /events/{event_id}/zones — Get all zones for an event
   */
  async getEventZones(eventId) {
    return fetchAPI(`/events/${eventId}/zones`);
  },

  /**
   * 4. GET /events/{event_id}/priorities — Get rescue priorities ordered by rank
   */
  async getEventPriorities(eventId) {
    return fetchAPI(`/events/${eventId}/priorities`);
  },

  /**
   * 5. GET /zones/{zone_id} — Get full zone risk overview
   */
  async getZoneRiskOverview(zoneId) {
    return fetchAPI(`/zones/${zoneId}`);
  },

  /**
   * 6. GET /zones/{zone_id}/evidence — Get observational evidence for a zone
   */
  async getZoneEvidence(zoneId) {
    return fetchAPI(`/zones/${zoneId}/evidence`);
  },

  /**
   * 7. GET /zones/{zone_id}/facilities — Get accessible emergency facilities for a zone
   */
  async getZoneFacilities(zoneId) {
    return fetchAPI(`/zones/${zoneId}/facilities`);
  },
};
