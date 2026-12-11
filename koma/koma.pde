void bindJavascript(JavaScript js) {
	javascript = js;
}
JavaScript javascript;

int mode = 0;
int state = 0;
int gameover_wait = 60*3;
boolean is_mouse_trg = false;
boolean is_mouse_pressed_pre = false;
boolean is_mobile_mode = false;
float stick_x = 0;
float stick_y = 0;
boolean pad_a_trg = false;
boolean mobile_start_trg = false;
PFont uiFont;
PFont asciiFont;
String[] koma_art = {
	"      __",
	"     / /__   ____    ____ ___    ____ _",
	"    / //_/  / __ \\  / __ `__ \\  / __ `/",
	"   / ,<    / /_/ / / / / / / / / /_/ /",
	"  /_/|_|   \\____/ /_/ /_/ /_/  \\__,_/"
};
CKoma koma;
int num_plate = 6;
CPlate[] plate = new CPlate[num_plate];
int score = 0;
int best_score = 0;

void setMobileMode(boolean m)
{
	is_mobile_mode = m;
}

void setStickInput(float x, float y)
{
	stick_x = constrain(x, -1, 1);
	stick_y = constrain(y, -1, 1);
}

void onPadAPress()
{
	pad_a_trg = true;
	mobile_start_trg = true;
}

void onCanvasTap()
{
	mobile_start_trg = true;
}

void reloadUiFont()
{
	uiFont = createFont("Press Start 2P", 16);
}

// setup
void setup()
{
	size(480, 480);

	frameRate(60);
	background(32);
	smooth();
	uiFont = createFont("Press Start 2P", 16);
	asciiFont = createFont("monospace", 17);
	textFont(uiFont, 16);

	koma = new CKoma(480/2, 480/2);
	float spdBase = 0.4;
	for(int i = 0; i < num_plate; i++) {
		plate[i] = new CPlate(spdBase);
		spdBase += 0.25;
	}
}

// draw
void draw() 
{
	background(32);

	// mouse trigger
	if(!is_mouse_pressed_pre && mousePressed) {
		is_mouse_trg = true;
	}
	else {
		is_mouse_trg = false;
	}
	is_mouse_pressed_pre = mousePressed;

	// koma action & change mode
	switch(mode) {
	case 0:		// start wait
		boolean start_trg = is_mobile_mode ? mobile_start_trg : is_mouse_trg;
		if(state > 10 && start_trg) {
			mode = 1;
			state = 0;
			if(javascript != null) {
				javascript.sePlayStart();
				javascript.bgmPlay();
			}
		}
		else {
			state++;
		}
		break;
	case 1:		// playing
		boolean jump_trg = is_mobile_mode ? pad_a_trg : is_mouse_trg;
		if(jump_trg == true) {
			koma.jump(10);
		}

		// koma moving
		if(is_mobile_mode) {
			float mag = sqrt(stick_x * stick_x + stick_y * stick_y);
			if(mag > 0.12) {
				koma.addvx(stick_x * 0.10);
				koma.addvy(stick_y * 0.10);
			}
		}
		else {
			float diffx = mouseX - koma.getx();
			float diffy = mouseY - koma.gety();
			float diffmin = 16;
			if(abs(diffx) > diffmin) {
				float addvx = 0.08;
				if(diffx < 0) {
					addvx *= -1;
				}
				koma.addvx(addvx);
			}
			if(abs(diffy) > diffmin) {
				float addvy = 0.08;
				if(diffy < 0) {
					addvy *= -1;
				}
				koma.addvy(addvy);
			}
		}
		koma.advance();
		break;
	case 2:		// game over
		koma.advance();
		if(state > gameover_wait + 60 * 3) {
			mode = 0;
			state = 0;
			koma.reset(480 / 2, 480 / 2);
			for(int i = 0; i < num_plate; i++) {
				plate[i].reset();
			}
			if(best_score < score) {
				best_score = score;
			}
			score = 0;
		}
		else {
			if(++state == 60) {
				if(javascript != null) {
					javascript.sePlayGameover();
				}
			}
		}
		break;
	}
	pad_a_trg = false;
	mobile_start_trg = false;

	// boards
	switch(mode) {
	case 1:
		boolean is_on_plate = koma.getz() != 0 ? true : false;
		float kx = koma.getx();
		float ky = koma.gety();
		for(int i = 0; i < num_plate; i++) {
			plate[i].advance();
			if(!is_on_plate) {
				if(plate[i].is_ptin(kx, ky)){
					is_on_plate = true;
				}
			}
		}

		if(!koma.is_falled()) {
			if(is_on_plate) {
				score++;
				if(koma.is_just_landing()) {
					if(javascript != null) {
						javascript.sePlayLanding();
					}
				}
			}
			else {
				koma.fall();
				mode = 2;
				state = 0;
			}
		}
		break;
	case 2:
		for(int i = 0; i < num_plate; i++) {
			plate[i].advance();
		}
		break;
	}

	// draw
	for(int i = 0; i < num_plate; i++) {
		plate[i].drawBack();
		plate[i].draw();
	}
	koma.draw();
	switch(mode) {
	case 2:
		int alpha = (state - gameover_wait) * 4;
		if(alpha < 0) {
			alpha = 0;
		}
		else if(alpha > 255) {
			alpha = 255;
		}
		fill(0, alpha);
		rectMode(CORNERS);
		rect(0, 0, 480, 480);
		break;
	}

	// print score
	textFont(uiFont, 16);
	textAlign(LEFT);
	printText("Score", 12, 28, false);
	printText(str(score), 192, 28, false);

	switch(mode) {
	case 0:
		printText("High Score", 12, 54, false);
		printText(str(best_score), 192, 54, false);
		drawKomaAscii(104);
		if(boolean(state & 0x40)) {
			printText(is_mobile_mode ? "Press A to Start" : "Click to Start", 240, 340, true);
		}
		break;
	case 2:
		if(boolean(state & 0x20)) {
			printText("GAME OVER!!!", 240, 248, true);
		}
		break;
	}
}


void drawKomaAscii(int startY)
{
	textFont(asciiFont, 17);
	textAlign(LEFT);
	int artX = int((480 - textWidth(koma_art[1])) / 2);
	int lineH = 18;
	for(int i = 0; i < koma_art.length; i++) {
		int y = startY + i * lineH;
		fill(24, 24, 24);
		text(koma_art[i], artX + 2, y + 2);
		if(i < 3) {
			fill(130, 245, 215);
		}
		else {
			fill(255, 155, 180);
		}
		text(koma_art[i], artX, y);
	}
	textFont(uiFont, 16);
}


void printText(String c, int x, int y, boolean centered)
{
	if(javascript != null) {
		javascript.drawCrispText(c, x, y, 16, centered);
		return;
	}
	textFont(uiFont, 16);
	textAlign(centered ? CENTER : LEFT);
	fill(32, 32, 32);
	text(c, x + 2, y + 2);
	fill(224, 224, 224);
	text(c, x, y);
	textAlign(LEFT);
}

// CKoma
class CKoma {
	float m_x;
	float m_y;
	float m_vx;
	float m_vy;
	float m_rot;
	float m_z;
	float m_vz;
	float m_sc;
	boolean m_is_falled;
	boolean m_is_just_landing;
	int m_jumpCnt;

	CKoma(float x, float y)
	{
		reset(x, y);
	}
	void reset(float x, float y)
	{
		m_x = x;
		m_y = y;
		m_vx = m_vy = 0;
		m_rot = 0;
		m_is_falled = false;
		m_is_just_landing = false;
		m_jumpCnt = 0;
		m_sc = 1;
	}
	float getx() { return m_x; }
	float gety() { return m_y; }
	float getz() { return m_z; }
	void setx(float x) { m_x = x; }
	void sety(float y) { m_y = y; }
	void addx(float ofsx) { m_x += ofsx; }
	void addy(float ofsy) { m_y += ofsy; }

	float getvx() { return m_x; }
	float getvy() { return m_y; }
	void setvx(float vx) { m_vx = vx; }
	void setvy(float vy) { m_vy = vy; }
	void addvx(float ofsvx) { m_vx += ofsvx; }
	void addvy(float ofsvy) { m_vy += ofsvy; }

	void jump(float vz)
	{
		if(m_jumpCnt < 3) {
			m_vz = vz;
			m_jumpCnt++;
			if(javascript != null) {
				javascript.sePlayJump();
			}
		}
	}
	boolean is_falled() { return m_is_falled; }
	boolean is_just_landing() { return m_is_just_landing; }
	void fall()
	{
		m_is_falled = true;
		if(javascript != null) {
			javascript.sePlayFalling();
		}
	}

	void advance()
	{
		m_is_just_landing = false;
		if(!m_is_falled) {
			if(m_z != 0 || m_vz != 0) {
				m_vx *= 0.95;
				m_vy *= 0.95;
				m_vz -= 0.3;
				m_z += m_vz;
				if(m_z <= 0) {
					m_z = 0;
					if(m_vz < -1) {
						m_is_just_landing = true;
						m_vz *= -0.5;
					}
					else {
						m_vz = 0;
						m_vx *= 0.3;
						m_vy *= 0.3;
					}
				}
			}
			else {
				m_vx *= 0.98;
				m_vy *= 0.98;
				m_jumpCnt = 0;
			}
			m_x += m_vx;
			m_y += m_vy;
			m_sc = 1 + m_z / (96 + m_z / 4);
		}
		else {
			m_sc -= 0.12;
		}
		m_rot -= 0.22;
	}

	void draw()
	{
		if(m_sc < 0.01) return;
		stroke(48);
		float r;

		if(m_sc >= 1) {
			fill(32, 32, 32);
			r = 46 + 20 * (1 - m_sc);
			if(r < 6) r = 6;
			ellipse(m_x + (m_sc - 0.9) * 48, m_y + (m_sc - 0.9) * 48, r, r);
		}

		fill(255, 192, 192);
		r = 48 * m_sc;
		ellipse(m_x, m_y, r, r);

		fill(160, 160, 160);
		r = 4 * m_sc;
		ellipse(m_x, m_y, r, r);

		fill(192, 256, 192);
		float ofsx = sin(m_rot) * 18 * m_sc;
		float ofsy = cos(m_rot) * 18 * m_sc;
		r = 4 * m_sc;
		ellipse(m_x + ofsx, m_y + ofsy, r, r);
		ellipse(m_x - ofsx, m_y - ofsy, r, r);
		ellipse(m_x + ofsy, m_y - ofsx, r, r);
		ellipse(m_x - ofsy, m_y + ofsx, r, r);
	}
}

// CPlate
class CPlate {
	float m_cx;
	float m_cy;
	float m_w;
	float m_h;
	color m_col;
	float m_vx;
	float m_vy;
	int m_mode;
	float m_spdBase;

	CPlate(float spdBase)
	{
		m_spdBase = spdBase;
		reset();
	}

	void reset()
	{

		setup_random(64);
		m_mode = 0;
	}

	void setup_random(int r)
	{
		float rot = random(PI*2);
		float x = sin(rot) * r + 480 / 2;
		float y = cos(rot) * r + 480 / 2;
		m_cx = x;
		m_cy = y;
		m_w = 128 + random(288);
		m_h = 128 + random(288);
		colorMode(HSB, 360, 100, 100);
		m_col = color(random(360), 62 + random(28), 58 + random(28));
		colorMode(RGB, 255);
		float spd1 = m_spdBase + random(0.25);
		float spd2 = random(0.25);
		m_vx = -sin(rot) * (spd1 + spd2);
		spd2 = random(0.25);
		m_vy = -cos(rot) * (spd1 + spd2);
	}

	boolean is_inscreen()
	{
		float hw = m_w / 2;
		float hh = m_h / 2;
		float x1 = m_cx - hw;
		float y1 = m_cy - hh;
		float x2 = x1 + m_w;
		float y2 = y1 + m_h;
		if(x2 < 0) {
			return false;
		}
		if(x1 > 480) {
			return false;
		}
		if(y2 < 0) {
			return false;
		}
		if(y1 > 480) {
			return false;
		}
		return true;
	}

	boolean is_ptin(float x, float y)
	{
		float hw = m_w / 2;
		float hh = m_h / 2;
		float x1 = m_cx - hw;
		float y1 = m_cy - hh;
		float x2 = x1 + m_w;
		float y2 = y1 + m_h;
		if(x1 < x && x < x2) {
			if(y1 < y && y < y2) {
				return true;
			}
		}
		return false;
	}

	void advance()
	{
		m_cx += m_vx;
		m_cy += m_vy;
		switch(m_mode) {
		case 0:
			if(is_inscreen() == true) {
				m_mode = 1;
			}
			break;
		case 1:
			if(is_inscreen() == false) {
				setup_random(576);
				m_mode = 0;
			}
			break;
		}
	}

	void draw()
	{
		stroke(48);
		rectMode(CENTER);
		fill(m_col);
		rect(m_cx, m_cy, m_w, m_h);
	}

	void drawBack()
	{
		noStroke();
		rectMode(CENTER);
		fill(48, 48, 48);
		rect(m_cx+1, m_cy+1, m_w, m_h);
	}
}

