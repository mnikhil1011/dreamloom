/**
 * A tiny storage interface so the invite rules can be tested against an
 * in-memory store and against the real Firestore emulator with one suite.
 * All reads in a transaction happen before its writes, as Firestore needs.
 */
export type Doc = Record<string, unknown>;

export interface Tx {
  get(collection: string, id: string): Promise<Doc | null>;
  /** Documents of [collection] whose [field] equals [value]. */
  where(collection: string, field: string, value: unknown): Promise<Array<{ id: string; data: Doc }>>;
  set(collection: string, id: string, data: Doc): void;
  update(collection: string, id: string, data: Doc): void;
  delete(collection: string, id: string): void;
}

export interface Store {
  run<T>(fn: (tx: Tx) => Promise<T>): Promise<T>;
}

/** In-memory store with copy-on-commit transactions (for unit tests). */
export class MemoryStore implements Store {
  readonly data = new Map<string, Map<string, Doc>>();
  private queue: Promise<unknown> = Promise.resolve();

  private col(name: string): Map<string, Doc> {
    let c = this.data.get(name);
    if (!c) {
      c = new Map();
      this.data.set(name, c);
    }
    return c;
  }

  run<T>(fn: (tx: Tx) => Promise<T>): Promise<T> {
    // Transactions run one at a time, like serialisable Firestore ones.
    const result = this.queue.then(async () => {
      const writes: Array<() => void> = [];
      const tx: Tx = {
        get: async (c, id) => {
          const d = this.col(c).get(id);
          return d ? structuredClone(d) : null;
        },
        where: async (c, field, value) =>
          [...this.col(c).entries()]
            .filter(([, d]) => d[field] === value)
            .map(([id, d]) => ({ id, data: structuredClone(d) })),
        set: (c, id, d) => writes.push(() => this.col(c).set(id, structuredClone(d))),
        update: (c, id, d) =>
          writes.push(() => this.col(c).set(id, { ...(this.col(c).get(id) ?? {}), ...structuredClone(d) })),
        delete: (c, id) => writes.push(() => this.col(c).delete(id)),
      };
      const out = await fn(tx);
      for (const w of writes) w();
      return out;
    });
    this.queue = result.catch(() => undefined);
    return result;
  }
}
