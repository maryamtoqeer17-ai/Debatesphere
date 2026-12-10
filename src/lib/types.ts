export type Debate={id:string;title:string;description:string;category:string;debate_type:string;image_url:string|null;created_at:string;creator_id:string;profiles?:{full_name:string|null}|null;};
export type Profile={id:string;full_name:string|null;bio:string|null;avatar_url:string|null;};
