"use client";

import Link from "next/link";
import { useCallback, useEffect } from "react";
import {
  type Branch,
  type OrderStatus,
  dayStart,
  money,
  run,
  statusLabels,
  wantedText,
} from "@/lib/admin";
import { db } from "@/lib/supabase";
import { useSession } from "@/components/session";
import { Empty, Heading, Ready, useLoaded } from "@/components/ui";

type Row = {
  id: string;
  number: string;
  branch_id: string;
  customer_name: string;
  status: OrderStatus;
  total: number;
  created_at: string;
  wanted_date: string | null;
  wanted_time: string | null;
  order_items: { product_name: string; quantity: number }[];
};

type Data = { today: Row[]; week: Row[]; waiting: Row[]; branches: Branch[] };

const columns =
  "id, number, branch_id, customer_name, status, total, created_at, wanted_date, wanted_time, order_items(product_name, quantity)";

export function DashboardSection() {
  const { tick } = useSession();
  const state = useLoaded<Data>(
    useCallback(async () => {
      const today = dayStart();
      const [week, waiting, branches] = await Promise.all([
        run(db().from("orders").select(columns).gte("created_at", dayStart(6)).order("created_at", { ascending: false }).limit(1000)),
        run(
          db()
            .from("orders")
            .select(columns)
            .not("status", "in", "(delivered,cancelled)")
            .order("wanted_date", { ascending: true, nullsFirst: true })
            .order("wanted_time", { ascending: true, nullsFirst: true })
            .limit(12),
        ),
        run(db().from("branches").select("*").order("sort_order")),
      ]);
      const rows = (week as unknown as Row[]).filter((row) => row.status !== "cancelled");
      return {
        week: rows,
        today: rows.filter((row) => Date.parse(row.created_at) >= Date.parse(today)),
        waiting: waiting as unknown as Row[],
        branches: branches as unknown as Branch[],
      };
    }, []),
  );

  const { reload } = state;
  useEffect(() => {
    if (tick > 0) void Promise.resolve().then(reload);
  }, [tick, reload]);

  return (
    <>
      <Heading title="Bugun" />
      <Ready state={state}>
        {({ today, week, waiting, branches }) => {
          const top = topProducts(week);
          return (
            <div className="today">
              <section className="today-hero">
                <p>
                  <b>{today.length}</b> ta buyurtma, <b>{money(sum(today))}</b>
                </p>
                <ul>
                  {branches.filter((branch) => branch.active).map((branch) => {
                    const rows = today.filter((row) => row.branch_id === branch.id);
                    return (
                      <li key={branch.id}>
                        <span>{branch.name}</span>
                        <span>{rows.length} ta</span>
                        <span className="money">{money(sum(rows))}</span>
                      </li>
                    );
                  })}
                </ul>
              </section>

              <section className="panel">
                <div className="panel-head">
                  <h2>Kutayotgan buyurtmalar</h2>
                  <Link href="/orders/">Hammasi</Link>
                </div>
                {waiting.length === 0 ? (
                  <Empty title="Hammasi topshirilgan" />
                ) : (
                  <ul className="rows">
                    {waiting.map((row) => (
                      <li key={row.id}>
                        <b>{row.number}</b>
                        <span>{row.customer_name}</span>
                        <span>{wantedText(row)}</span>
                        <span className={`badge ${row.status}`}>{statusLabels[row.status]}</span>
                      </li>
                    ))}
                  </ul>
                )}
              </section>

              <section className="panel">
                <div className="panel-head"><h2>7 kunda ko‘p sotilgan</h2></div>
                {top.length === 0 ? (
                  <Empty title="Hali buyurtma yo‘q" />
                ) : (
                  <ul className="rows two">
                    {top.map(([name, count]) => (
                      <li key={name}><span>{name}</span><b>{count} dona</b></li>
                    ))}
                  </ul>
                )}
                <p className="muted">
                  Haftada {week.length} ta buyurtma, {money(sum(week))}. Bekor qilinganlari hisobga kirmaydi.
                </p>
              </section>
            </div>
          );
        }}
      </Ready>
    </>
  );
}

function sum(rows: Row[]) {
  return rows.reduce((total, row) => total + row.total, 0);
}

function topProducts(rows: Row[]) {
  const counts = new Map<string, number>();
  for (const row of rows) {
    for (const item of row.order_items) {
      counts.set(item.product_name, (counts.get(item.product_name) ?? 0) + item.quantity);
    }
  }
  return [...counts].sort((a, b) => b[1] - a[1]).slice(0, 6);
}
