/**
 * ResQVision — React Hook Integration Example
 * ============================================
 * Example custom React hook demonstrating how frontend components
 * fetch disaster events, zones, priorities, and zone risk overviews.
 */

import { useState, useEffect, useCallback } from 'react';
import { resqvisionApi } from './apiClient';

export function useResQVision(eventId = null, selectedZoneId = null) {
  const [events, setEvents] = useState([]);
  const [zones, setZones] = useState([]);
  const [priorities, setPriorities] = useState([]);
  const [activeZoneOverview, setActiveZoneOverview] = useState(null);
  const [zoneEvidence, setZoneEvidence] = useState([]);
  const [zoneFacilities, setZoneFacilities] = useState([]);
  
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  // 1. Fetch disaster events list
  useEffect(() => {
    let isMounted = true;
    resqvisionApi.getEvents()
      .then((data) => {
        if (isMounted) {
          setEvents(data.events || []);
          setLoading(false);
        }
      })
      .catch((err) => {
        if (isMounted) {
          setError(err.message);
          setLoading(false);
        }
      });
    return () => { isMounted = false; };
  }, []);

  // 2. Fetch zones and rescue priorities when an event is selected
  useEffect(() => {
    if (!eventId) return;
    let isMounted = true;
    setLoading(true);

    Promise.all([
      resqvisionApi.getEventZones(eventId),
      resqvisionApi.getEventPriorities(eventId),
    ])
      .then(([zonesData, prioritiesData]) => {
        if (isMounted) {
          setZones(zonesData);
          setPriorities(prioritiesData);
          setLoading(false);
        }
      })
      .catch((err) => {
        if (isMounted) {
          setError(err.message);
          setLoading(false);
        }
      });

    return () => { isMounted = false; };
  }, [eventId]);

  // 3. Fetch detailed overview, evidence, and facilities when a zone is selected
  const selectZone = useCallback(async (zoneId) => {
    if (!zoneId) return;
    try {
      const [overview, evidence, facilities] = await Promise.all([
        resqvisionApi.getZoneRiskOverview(zoneId),
        resqvisionApi.getZoneEvidence(zoneId),
        resqvisionApi.getZoneFacilities(zoneId),
      ]);
      setActiveZoneOverview(overview);
      setZoneEvidence(evidence);
      setZoneFacilities(facilities);
    } catch (err) {
      console.error('Error fetching zone details:', err);
    }
  }, []);

  useEffect(() => {
    if (selectedZoneId) {
      selectZone(selectedZoneId);
    }
  }, [selectedZoneId, selectZone]);

  return {
    events,
    zones,
    priorities,
    activeZoneOverview,
    zoneEvidence,
    zoneFacilities,
    loading,
    error,
    selectZone,
  };
}
