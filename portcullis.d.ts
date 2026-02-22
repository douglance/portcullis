export interface PortOptions {
  min?: number;
  max?: number;
}
export function getPort(dir?: string, options?: PortOptions): number;
export default getPort;
