"use client";

import "leaflet/dist/leaflet.css";
import type { Map as LeafletMap, Marker } from "leaflet";
import { useEffect, useRef } from "react";
import { mapLink } from "@/lib/admin";

export type Point = { latitude: number; longitude: number };

const valley: Point = { latitude: 41.09, longitude: 71.86 };

export const openedFromDisk = () => window.location.protocol === "file:";

type Props = {
  value: Point | null;
  onChange: (point: Point) => void;
};

/**
 * Panel diskdan ochilganda OpenStreetMap xarita bermaydi (u sayt manzilini talab qiladi),
 * shuning uchun nuqta Google Maps'dan ko‘chirib yoziladi.
 */
export function MapPicker(props: Props) {
  if (openedFromDisk()) {
    const { value } = props;
    return (
      <div className="map-off">
        <p>
          Panel kompyuterdagi fayldan ochilgan, bunda karta ko‘rinmaydi. Google Maps’da filial
          turgan joyni o‘ng tugma bilan bosing, chiqqan raqamlarni nusxalab, pastga qo‘ying.
        </p>
        <a
          className="button"
          href={value ? mapLink(value.latitude, value.longitude) : "https://www.google.com/maps"}
          target="_blank"
          rel="noreferrer"
        >
          Google Maps’ni ochish
        </a>
      </div>
    );
  }
  return <LiveMap {...props} />;
}

/** Xaritani bosib yoki belgini surib nuqta tanlanadi. */
function LiveMap({ value, onChange }: Props) {
  const host = useRef<HTMLDivElement>(null);
  const map = useRef<LeafletMap | null>(null);
  const marker = useRef<Marker | null>(null);
  const change = useRef(onChange);
  const initial = useRef(value);

  useEffect(() => {
    change.current = onChange;
  }, [onChange]);

  useEffect(() => {
    let live = true;
    void import("leaflet").then(({ default: L }) => {
      if (!live || !host.current || map.current) return;
      const start = initial.current;
      const center = start ?? valley;
      const view = L.map(host.current, { attributionControl: true }).setView(
        [center.latitude, center.longitude],
        start ? 16 : 11,
      );
      view.attributionControl.setPrefix(false);
      L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
        maxZoom: 19,
        attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>',
      }).addTo(view);
      const icon = L.divIcon({
        className: "map-pin",
        html: '<svg width="36" height="46" viewBox="0 0 36 46"><path d="M18 45S35 28 35 17a17 17 0 10-34 0c0 11 17 28 17 28z" fill="#66001e" stroke="#fff" stroke-width="2"/><circle cx="18" cy="17" r="6" fill="#ffcc7f"/></svg>',
        iconSize: [36, 46],
        iconAnchor: [18, 46],
      });
      const place = (latitude: number, longitude: number) => {
        if (marker.current) {
          marker.current.setLatLng([latitude, longitude]);
          return;
        }
        const pin = L.marker([latitude, longitude], { icon, draggable: true, title: "Filial joyi" }).addTo(view);
        pin.on("dragend", () => {
          const { lat, lng } = pin.getLatLng();
          change.current({ latitude: lat, longitude: lng });
        });
        marker.current = pin;
      };
      if (start) place(start.latitude, start.longitude);
      view.on("click", (event) => {
        place(event.latlng.lat, event.latlng.lng);
        change.current({ latitude: event.latlng.lat, longitude: event.latlng.lng });
      });
      map.current = view;
    });
    return () => {
      live = false;
      map.current?.remove();
      map.current = null;
      marker.current = null;
    };
  }, []);

  // Koordinata qo‘lda yozilganda xarita ham shu joyga o‘tadi.
  useEffect(() => {
    if (!value || !map.current || !marker.current) return;
    const now = marker.current.getLatLng();
    if (now.lat === value.latitude && now.lng === value.longitude) return;
    marker.current.setLatLng([value.latitude, value.longitude]);
    map.current.setView([value.latitude, value.longitude], Math.max(map.current.getZoom(), 15));
  }, [value]);

  return <div ref={host} className="map" role="application" aria-label="Filial joyini tanlash xaritasi" />;
}
