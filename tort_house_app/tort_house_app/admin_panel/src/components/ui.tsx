"use client";

import {
  type ReactNode,
  createContext,
  useCallback,
  useContext,
  useEffect,
  useId,
  useRef,
  useState,
} from "react";
import { errorText, imageSrc } from "@/lib/admin";

// ----------------------------------------------------------------- belgilar

const paths = {
  home: "M3 11l9-8 9 8v10h-6v-6H9v6H3z",
  orders: "M5 3h14v18l-3-2-2 2-2-2-2 2-2-2-3 2zM9 8h6M9 12h6",
  cake: "M4 20h16M5 20v-7h14v7M5 16c2 2 3-1 4.7 0s2.8 1 4.6 0S17 18 19 16M12 13V8M12 5v0",
  grid: "M4 4h7v7H4zM13 4h7v7h-7zM4 13h7v7H4zM13 13h7v7h-7z",
  store: "M4 9l1.5-5h13L20 9M4 9v11h16V9M4 9c0 3 4 3 4 0 0 3 4 3 4 0 0 3 4 3 4 0 0 3 4 3 4 0M10 20v-6h4v6",
  image: "M4 5h16v14H4zM4 16l5-5 4 4 3-3 4 4M15.5 9v0",
  gift: "M3 8h18v4H3zM5 12h14v9H5zM12 8v13M12 8c-3-5-7-2-4 0m4 0c3-5 7-2 4 0",
  settings: "M4 7h10M18 7h2M4 17h2M10 17h10M16 5v4M8 15v4",
  up: "M6 15l6-6 6 6",
  down: "M6 9l6 6 6-6",
  edit: "M4 20h4L19 9l-4-4L4 16zM13 7l4 4",
  trash: "M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13",
  plus: "M12 5v14M5 12h14",
  close: "M6 6l12 12M18 6L6 18",
  menu: "M4 7h16M4 12h16M4 17h16",
  bell: "M6 17V11a6 6 0 0112 0v6l2 2H4zM10 21h4",
  bellOff: "M6 17V11a6 6 0 0112 0v6l2 2H4zM10 21h4M4 4l16 17",
  play: "M7 4l12 8-12 8z",
  phone: "M6 3l4 1 1 4-2 2a12 12 0 005 5l2-2 4 1 1 4c-1 2-3 3-5 2C10 18 6 14 4 8 3 6 4 4 6 3z",
  pin: "M12 21s7-6.5 7-12a7 7 0 00-14 0c0 5.5 7 12 7 12zM12 11.5a2.5 2.5 0 100-5 2.5 2.5 0 000 5z",
  clock: "M12 21a9 9 0 100-18 9 9 0 000 18zM12 7v5l3 2",
  truck: "M2 6h12v11H2zM14 10h4l4 4v3h-8zM7 19.5a2 2 0 100-4 2 2 0 000 4zM17.5 19.5a2 2 0 100-4 2 2 0 000 4z",
  note: "M5 4h14v16H5zM9 9h6M9 13h4",
  refresh: "M20 11a8 8 0 10-2.3 6.3M20 5v6h-6",
  logout: "M10 4H5v16h5M14 8l4 4-4 4M18 12H9",
} as const;

export type IconName = keyof typeof paths;

export function Icon({ name, size = 20 }: { name: IconName; size?: number }) {
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth={1.9}
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
    >
      <path d={paths[name]} />
    </svg>
  );
}

// -------------------------------------------------------------------- xabar

const ToastContext = createContext<(text: string, bad?: boolean) => void>(() => {});

export function useToast() {
  return useContext(ToastContext);
}

export function ToastProvider({ children }: { children: ReactNode }) {
  const [toast, setToast] = useState<{ text: string; bad: boolean; id: number } | null>(null);
  const show = useCallback((text: string, bad = false) => {
    setToast({ text, bad, id: Date.now() });
  }, []);
  useEffect(() => {
    if (!toast) return;
    const timer = setTimeout(() => setToast(null), toast.bad ? 7000 : 2600);
    return () => clearTimeout(timer);
  }, [toast]);
  return (
    <ToastContext.Provider value={show}>
      {children}
      <div className="toast-area" role="status" aria-live="polite">
        {toast && (
          <div key={toast.id} className={toast.bad ? "toast bad" : "toast"}>
            {toast.text}
          </div>
        )}
      </div>
    </ToastContext.Provider>
  );
}

// ------------------------------------------------------------- ma’lumot olish

export type Loaded<T> = {
  data: T | null;
  error: string;
  reload: () => Promise<void>;
  setData: (update: (data: T) => T) => void;
};

/** `load` o‘zgarganda va `reload()` chaqirilganda bazadan qayta o‘qiydi. */
export function useLoaded<T>(load: () => Promise<T>): Loaded<T> {
  const [data, setState] = useState<T | null>(null);
  const [error, setError] = useState("");
  const latest = useRef(0);

  const reload = useCallback(async () => {
    const request = ++latest.current;
    try {
      const next = await load();
      if (request !== latest.current) return;
      setState(next);
      setError("");
    } catch (problem) {
      if (request === latest.current) setError(errorText(problem));
    }
  }, [load]);

  useEffect(() => {
    // Birinchi yuklash: holat so‘rov tugagandan keyin o‘zgaradi.
    void Promise.resolve().then(reload);
  }, [reload]);

  const setData = useCallback((update: (data: T) => T) => {
    setState((current) => (current === null ? current : update(current)));
  }, []);

  return { data, error, reload, setData };
}

/** Yuklanish, xato va tayyor holatni bir xil ko‘rsatadi. */
export function Ready<T>({
  state,
  children,
}: {
  state: Loaded<T>;
  children: (data: T) => ReactNode;
}) {
  return (
    <>
      {state.error && (
        <div className="alert" role="alert">
          <span>{state.error}</span>
          <button type="button" className="button small" onClick={() => void state.reload()}>
            Qayta urinish
          </button>
        </div>
      )}
      {state.data !== null
        ? children(state.data)
        : !state.error && <div className="loading">Yuklanmoqda…</div>}
    </>
  );
}

// ------------------------------------------------------------------ qismlar

export function Heading({
  title,
  hint,
  children,
}: {
  title: string;
  hint?: string;
  children?: ReactNode;
}) {
  return (
    <div className="heading">
      <div>
        <h1>{title}</h1>
        {hint && <p>{hint}</p>}
      </div>
      {children && <div className="heading-actions">{children}</div>}
    </div>
  );
}

export function Empty({ title, hint }: { title: string; hint?: string }) {
  return (
    <div className="empty">
      <b>{title}</b>
      {hint && <p>{hint}</p>}
    </div>
  );
}

export function Thumb({
  src,
  wide = false,
  focusY,
}: {
  src: string;
  wide?: boolean;
  focusY?: number;
}) {
  const url = imageSrc(src);
  return (
    <span className={wide ? "thumb wide" : "thumb"}>
      {url && (
        // Rasm manzili bazadan keladi, next/image statik saytda ishlamaydi.
        // eslint-disable-next-line @next/next/no-img-element
        <img
          src={url}
          alt=""
          loading="lazy"
          style={focusY === undefined ? undefined : { objectPosition: `50% ${(focusY + 1) * 50}%` }}
          onError={(event) => {
            event.currentTarget.style.visibility = "hidden";
          }}
        />
      )}
    </span>
  );
}

export function Switch({
  checked,
  onChange,
  label,
  disabled = false,
}: {
  checked: boolean;
  onChange: (value: boolean) => void;
  label: string;
  disabled?: boolean;
}) {
  return (
    <button
      type="button"
      role="switch"
      aria-checked={checked}
      aria-label={label}
      title={label}
      disabled={disabled}
      className="switch"
      onClick={() => onChange(!checked)}
    >
      <span />
    </button>
  );
}

export function SwitchRow({
  label,
  hint,
  checked,
  onChange,
}: {
  label: string;
  hint?: string;
  checked: boolean;
  onChange: (value: boolean) => void;
}) {
  return (
    <div className="switch-row">
      <div>
        <b>{label}</b>
        {hint && <small>{hint}</small>}
      </div>
      <Switch checked={checked} onChange={onChange} label={label} />
    </div>
  );
}

export function Field({
  label,
  hint,
  full = false,
  children,
}: {
  label: string;
  hint?: string;
  full?: boolean;
  children: ReactNode;
}) {
  return (
    <label className={full ? "field full" : "field"}>
      <span>{label}</span>
      {children}
      {hint && <small>{hint}</small>}
    </label>
  );
}

export function MoveButtons({
  index,
  count,
  onMove,
}: {
  index: number;
  count: number;
  onMove: (to: number) => void;
}) {
  return (
    <span className="move">
      <button type="button" className="icon-button" title="Yuqoriga" aria-label="Yuqoriga" disabled={index === 0} onClick={() => onMove(index - 1)}>
        <Icon name="up" size={16} />
      </button>
      <button type="button" className="icon-button" title="Pastga" aria-label="Pastga" disabled={index === count - 1} onClick={() => onMove(index + 1)}>
        <Icon name="down" size={16} />
      </button>
    </span>
  );
}

export function ImageField({
  label,
  hint,
  value,
  file,
  onFile,
  wide = false,
  focusY,
}: {
  label: string;
  hint: string;
  value: string;
  file: File | null;
  onFile: (file: File | null) => void;
  wide?: boolean;
  focusY?: number;
}) {
  const id = useId();
  const [preview, setPreview] = useState("");

  function choose(next: File | null) {
    if (!next) return;
    setPreview((old) => {
      if (old) URL.revokeObjectURL(old);
      return URL.createObjectURL(next);
    });
    onFile(next);
  }

  return (
    <div className="field full">
      <span>{label}</span>
      <label htmlFor={id} className={wide ? "image-drop wide" : "image-drop"}>
        <Thumb key={preview || value} src={file ? preview : value} wide={wide} focusY={focusY} />
        <span>
          <b>{value || file ? "Boshqa rasm tanlash" : "Rasm tanlash"}</b>
          <small>{hint}</small>
        </span>
      </label>
      <input
        id={id}
        className="sr-only"
        type="file"
        accept="image/*"
        aria-label={label}
        onChange={(event) => choose(event.currentTarget.files?.[0] ?? null)}
      />
    </div>
  );
}

// -------------------------------------------------------------------- oyna

export function Dialog({
  title,
  onClose,
  children,
  side = false,
  alarm = false,
}: {
  title: string;
  onClose: () => void;
  children: ReactNode;
  side?: boolean;
  alarm?: boolean;
}) {
  const ref = useRef<HTMLDialogElement>(null);
  const titleId = useId();

  useEffect(() => {
    const dialog = ref.current;
    if (!dialog || dialog.open) return;
    dialog.showModal();
    return () => dialog.close();
  }, []);

  return (
    <dialog
      ref={ref}
      className={side ? "dialog side" : alarm ? "dialog alarm" : "dialog"}
      aria-labelledby={titleId}
      onCancel={(event) => {
        event.preventDefault();
        onClose();
      }}
      onMouseDown={(event) => {
        // Yozilgan ma’lumot yo‘qolmasin: tahrirlash oynasi fonni bosganda yopilmaydi.
        if (side && event.target === event.currentTarget) onClose();
      }}
    >
      <div className="dialog-body">
        <div className="dialog-heading">
          <h2 id={titleId}>{title}</h2>
          {alarm ? (
            <button type="button" className="button small" onClick={onClose}>
              <Icon name="bellOff" size={17} /> Tovushni to‘xtatish
            </button>
          ) : (
            <button type="button" className="icon-button" aria-label="Yopish" title="Yopish" onClick={onClose}>
              <Icon name="close" size={18} />
            </button>
          )}
        </div>
        {children}
      </div>
    </dialog>
  );
}

/** Saqlash tugmasi, xato matni va ikki marta bosilishdan himoya. */
export function EditorForm({
  children,
  onSave,
  onClose,
  onDelete,
  deleteLabel = "O‘chirish",
  deleteQuestion,
  saveLabel = "Saqlash",
  busyLabel = "Saqlanmoqda…",
}: {
  children: ReactNode;
  /** Matn qaytarsa, u xato sifatida ko‘rsatiladi va oyna ochiq qoladi. */
  onSave: () => Promise<string | void>;
  onClose: () => void;
  onDelete?: () => Promise<void>;
  deleteLabel?: string;
  deleteQuestion?: string;
  saveLabel?: string;
  busyLabel?: string;
}) {
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  const [asking, setAsking] = useState(false);

  async function perform(action: () => Promise<string | void>) {
    if (busy) return;
    setBusy(true);
    setError("");
    try {
      const problem = await action();
      if (problem) setError(problem);
      else onClose();
    } catch (failure) {
      setError(errorText(failure));
    } finally {
      setBusy(false);
      setAsking(false);
    }
  }

  return (
    <form
      onSubmit={(event) => {
        event.preventDefault();
        void perform(onSave);
      }}
    >
      <div className="form-grid">{children}</div>
      {error && <div className="alert" role="alert">{error}</div>}
      <div className="dialog-actions">
        {onDelete &&
          (asking ? (
            <span className="ask">
              {deleteQuestion ?? "O‘chirilsinmi?"}
              <button type="button" className="button danger small" disabled={busy} onClick={() => void perform(onDelete)}>
                Ha
              </button>
              <button type="button" className="button small" onClick={() => setAsking(false)}>
                Yo‘q
              </button>
            </span>
          ) : (
            <button type="button" className="button quiet" onClick={() => setAsking(true)}>
              <Icon name="trash" size={17} /> {deleteLabel}
            </button>
          ))}
        <span className="spacer" />
        <button type="button" className="button" onClick={onClose}>
          Bekor qilish
        </button>
        <button type="submit" className="button primary" disabled={busy}>
          {busy ? busyLabel : saveLabel}
        </button>
      </div>
    </form>
  );
}
