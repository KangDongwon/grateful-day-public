// Mirrors the app's kDebugMode collection split: local dev (`npm run dev`)
// targets zDebug_* collections, the deployed build targets production.
export const useDebugCollections = import.meta.env.DEV;

const prefix = useDebugCollections ? 'zDebug_' : '';

/// Returns the environment-aware collection name (adds `zDebug_` in dev).
export function col(name: string): string {
  return `${prefix}${name}`;
}
