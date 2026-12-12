/** Schema v1 with its topic schemas: the validator, and `$ref` lookup for normalization. */

import { Ajv2020, type ValidateFunction } from "ajv/dist/2020.js";
import { envelopeSchema, topicSchemas } from "./generated/schemas.ts";

/** The parts of a schema node that normalization reads. */
export interface SchemaNode {
  $id?: string;
  $ref?: string;
  type?: string | string[];
  anyOf?: SchemaNode[];
  items?: SchemaNode;
  properties?: Record<string, SchemaNode>;
  additionalProperties?: SchemaNode | boolean;
  maxProperties?: number;
}

/** A schema together with the id that its own relative `$ref`s start from. */
export interface Schema {
  node: SchemaNode;
  base: string;
}

const envelope = envelopeSchema as unknown as SchemaNode & {
  $id: string;
  $defs: { topics: { properties: Record<string, unknown> } };
};
const documents = [envelope, ...(topicSchemas as unknown as SchemaNode[])];
const byId = new Map(documents.map((document) => [document.$id as string, document]));

export const rootSchema: Schema = { node: envelope, base: envelope.$id };

/** Ids of the topics this version has a schema for. */
export const knownTopics: ReadonlySet<string> = new Set(
  Object.keys(envelope.$defs.topics.properties),
);

export function resolveRef(ref: string, base: string): Schema {
  const url = new URL(ref, base);
  const pointer = decodeURIComponent(url.hash.slice(1));
  url.hash = "";
  let node: unknown = byId.get(url.href);
  for (const token of pointer.split("/").slice(1)) {
    node = (node as Record<string, unknown> | undefined)?.[
      token.replaceAll("~1", "/").replaceAll("~0", "~")
    ];
  }
  if (node === undefined) throw new Error(`schema $ref not found: ${ref} from ${base}`);
  return { node: node as SchemaNode, base: url.href };
}

let validator: ValidateFunction | undefined;

/** A validator for the export envelope that also resolves each topic's own schema. */
export function exportValidator(): ValidateFunction {
  if (!validator) {
    // Strict mode rejects valid draft 2020-12, such as a `$ref` beside `properties`.
    const ajv = new Ajv2020({ strict: false });
    for (const document of documents.slice(1)) ajv.addSchema(document);
    validator = ajv.compile(envelope);
  }
  return validator;
}
