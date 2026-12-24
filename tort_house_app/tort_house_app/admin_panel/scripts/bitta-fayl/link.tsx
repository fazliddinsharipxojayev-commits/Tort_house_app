import type { AnchorHTMLAttributes } from "react";
import { toHash } from "./navigation";

export default function Link({ href = "/", ...rest }: AnchorHTMLAttributes<HTMLAnchorElement>) {
  return <a href={toHash(href)} {...rest} />;
}
