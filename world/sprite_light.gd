class_name SpriteLight
## แสงบนภาพพิกเซลยืน (ตัวละคร มอนสเตอร์ ของตกแต่ง) ใช้กติกาเดียวกับพื้นและกำแพง (DesertKit.BRUSH) จึงดูเป็นภาพเดียวกัน
## ทุกพิกเซลมีทิศของตัวเอง: ใกล้ขอบซ้ายหันซ้าย ใกล้หัวหันขึ้น ไฟข้าง ๆ จึงติดเฉพาะฝั่งที่โดน เส้นขอบเข้มของภาพไม่ถูกย้อมให้สว่าง
##   ใน fragment():  cel = เลขพิกเซล;  vec4 f = figure(...);  NORMAL = f.xyz;  brim = f.w;

const CODE := """
varying vec2 cel;
varying float brim; // 1 = พิกเซลติดขอบภาพ
vec4 figure(vec4 near, vec4 far, mat4 view, mat4 inv_view) { // near/far = ความทึบ (ซ้าย ขวา บน ล่าง) ห่าง 2 และ 5 พิกเซล
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), inv_view[2].xyz));
	vec3 fwd = normalize(cross(right, vec3(0.0, 1.0, 0.0)));
	float x = (near.x - near.y) * 0.6 + (far.x - far.y) * 0.35;
	float y = (near.w - near.z) * 0.5 + (far.w - far.z) * 0.3;
	return vec4(normalize((view * vec4(normalize(right * x + vec3(0.0, 1.0, 0.0) * (y + 0.42) + fwd * 0.72), 0.0)).xyz), 1.0 - min(min(near.x, near.y), near.z));
}
void light() {
	float d = dot(NORMAL, LIGHT);
	float back = LIGHT_IS_DIRECTIONAL ? clamp(-LIGHT.z, 0.0, 1.0) : 0.0;
	d = clamp(d * 0.62 + 0.3, 0.0, 1.0);
	if (!LIGHT_IS_DIRECTIONAL) d = 0.12 + d * 0.85;
	float x = sqrt(d * ATTENUATION) * 5.0 + 0.42 + 0.12 * mod(cel.x + cel.y, 2.0);
	float b = floor(x) / 5.0;
	float lit = b * b + back * brim * step(0.34, d) * ATTENUATION * 0.7; // แดดจากข้างหลังเก็บขอบตัว
	DIFFUSE_LIGHT += lit * LIGHT_COLOR / PI;
}
"""
