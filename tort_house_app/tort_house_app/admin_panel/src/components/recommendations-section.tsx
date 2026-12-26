"use client";

import { useCallback, useState } from "react";
import { type Category, errorText, run } from "@/lib/admin";
import { db } from "@/lib/db";
import { Empty, Heading, Icon, Ready, useLoaded, useToast } from "@/components/ui";

type Recommendation = {
  id: string;
  primaryCategoryIds: string[];
  recommendedCategoryIds: string[];
};

type PageData = { categories: Category[]; rules: Recommendation[] };

function parseRules(value: unknown): Recommendation[] {
  if (!Array.isArray(value)) return [];
  return value.flatMap((item, index) => {
    if (!item || typeof item !== "object") return [];
    const row = item as Record<string, unknown>;
    return [{
      id: typeof row.id === "string" ? row.id : `rule-${index}`,
      primaryCategoryIds: Array.isArray(row.primary_category_ids)
        ? row.primary_category_ids.filter((id): id is string => typeof id === "string")
        : [],
      recommendedCategoryIds: Array.isArray(row.recommended_category_ids)
        ? row.recommended_category_ids.filter((id): id is string => typeof id === "string")
        : [],
    }];
  });
}

export function RecommendationsSection() {
  const state = useLoaded<PageData>(useCallback(async () => {
    const [categoryRows, settingRows] = await Promise.all([
      run(db().from("categories").select("*").order("sort_order").order("name")),
      run(db().from("settings").select("key, value")),
    ]);
    const categories = (categoryRows as Category[]).filter(
      (category) => category.active && !category.id.startsWith("clopos-category-"),
    );
    const setting = (settingRows as { key: string; value: unknown }[])
      .find((row) => row.key === "product_recommendations");
    return { categories, rules: parseRules(setting?.value) };
  }, []));

  return <Ready state={state}>{(data) => <RecommendationEditor data={data} />}</Ready>;
}

function RecommendationEditor({ data }: { data: PageData }) {
  const toast = useToast();
  const [rules, setRules] = useState(data.rules);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");

  function updateRule(id: string, update: (rule: Recommendation) => Recommendation) {
    setRules((items) => items.map((item) => item.id === id ? update(item) : item));
  }

  function togglePrimary(rule: Recommendation, categoryId: string) {
    updateRule(rule.id, (current) => ({
      ...current,
      primaryCategoryIds: current.primaryCategoryIds.includes(categoryId)
        ? current.primaryCategoryIds.filter((id) => id !== categoryId)
        : [...current.primaryCategoryIds, categoryId],
    }));
  }

  function toggleRecommended(rule: Recommendation, categoryId: string) {
    if (!rule.recommendedCategoryIds.includes(categoryId) && rule.recommendedCategoryIds.length >= 6) {
      setError("Har bir asosiy kategoriya uchun ko‘pi bilan 6 ta tavsiya tanlang.");
      return;
    }
    setError("");
    updateRule(rule.id, (current) => ({
      ...current,
      recommendedCategoryIds: current.recommendedCategoryIds.includes(categoryId)
        ? current.recommendedCategoryIds.filter((id) => id !== categoryId)
        : [...current.recommendedCategoryIds, categoryId],
    }));
  }

  async function save() {
    if (rules.some((rule) => rule.primaryCategoryIds.length === 0 || rule.recommendedCategoryIds.length === 0)) {
      setError("Har bir tavsiyada kamida bitta «Asosiy» va bitta «Asosiyga tavsiya» kategoriyasini belgilang.");
      return;
    }
    setError("");
    setBusy(true);
    try {
      const value = rules.map((rule) => ({
        primary_category_ids: rule.primaryCategoryIds,
        recommended_category_ids: rule.recommendedCategoryIds,
      }));
      await run(db().from("settings").upsert(
        [{ key: "product_recommendations", value }],
        { onConflict: "key" },
      ).select("key"));
      toast("Tavsiyalar ilovaga uzatildi");
    } catch (failure) {
      setError(errorText(failure));
    } finally {
      setBusy(false);
    }
  }

  return (
    <>
      <Heading title="Tavsiyalar" hint="Mahsulot sahifasidagi «Birga tanovvul qiling» bo‘limi uchun kategoriya tartibini belgilang.">
        <button
          type="button"
          className="button primary"
          onClick={() => setRules((items) => [...items, {
            id: `rule-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`,
            primaryCategoryIds: [],
            recommendedCategoryIds: [],
          }])}
        >
          <Icon name="plus" size={18} /> Yangi tavsiya joriy qilish
        </button>
      </Heading>
      {rules.length === 0 && <Empty title="Tavsiya hali yo‘q" hint="Yangi tavsiya qo‘shib, asosiy va tavsiya qilinadigan kategoriyalarni belgilang." />}
      <div className="recommendation-list">
        {rules.map((rule, index) => (
          <section className="panel recommendation-rule" key={rule.id}>
            <div className="recommendation-heading">
              <h2>{index + 1}-tavsiya</h2>
              <button type="button" className="button quiet" onClick={() => setRules((items) => items.filter((item) => item.id !== rule.id))}>
                <Icon name="trash" size={18} /> O‘chirish
              </button>
            </div>
            <h3>Asosiy</h3>
            <p className="muted">Tanlangan kategoriya mahsulotidan tavsiyalar ochiladi.</p>
            {data.categories.length === 0 ? <Empty title="Kategoriya yo‘q" hint="Avval «Kategoriyalar» bo‘limida kategoriya yarating." /> : (
              <div className="settings-category-grid">
                {data.categories.map((category) => (
                  <button
                    type="button"
                    key={`primary-${category.id}`}
                    className={rule.primaryCategoryIds.includes(category.id) ? "settings-category selected" : "settings-category"}
                    aria-pressed={rule.primaryCategoryIds.includes(category.id)}
                    onClick={() => togglePrimary(rule, category.id)}
                  >{category.name}</button>
                ))}
              </div>
            )}
            <h3>Asosiyga tavsiya</h3>
            <p className="muted">Belgilanganda tanlangan tartibdagi 1–6 raqamlari ilovada ishlatiladi.</p>
            <div className="settings-category-grid">
              {data.categories.map((category) => {
                const position = rule.recommendedCategoryIds.indexOf(category.id);
                return (
                  <button
                    type="button"
                    key={`recommended-${category.id}`}
                    className={position >= 0 ? "settings-category selected" : "settings-category"}
                    aria-pressed={position >= 0}
                    onClick={() => toggleRecommended(rule, category.id)}
                  >
                    {position >= 0 && <span className="recommendation-number">{position + 1}</span>}
                    {category.name}
                  </button>
                );
              })}
            </div>
          </section>
        ))}
      </div>
      {error && <div className="alert" role="alert">{error}</div>}
      <div className="dialog-actions">
        <span className="spacer" />
        <button type="button" className="button primary" disabled={busy || rules.length === 0} onClick={() => void save()}>
          {busy ? "Uzatilyapti…" : "O‘zgarishlarni uzatish"}
        </button>
      </div>
    </>
  );
}