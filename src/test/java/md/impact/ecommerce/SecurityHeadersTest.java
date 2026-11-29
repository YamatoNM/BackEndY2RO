package md.impact.ecommerce;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureWebMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

@SpringBootTest
@AutoConfigureMockMvc
public class SecurityHeadersTest {
    @Autowired
    MockMvc mvc;

    @Test
    void register_with_absurdly_long_password_is_rejected_before_hashing() throws Exception{
        String absurdly_long_password = "a".repeat(500);
        String body = "{\"email\":\"anyemail@gmail.com\",\"password\":\"" +absurdly_long_password
        + "\"}";

        mvc.perform(post("/api/auth/register")
                .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.message").exists());
    }

    @Test
    void sql_injection_shaped_filter_value_is_rejected_cleanly_not_an_absurdly_blank_500_error_code_sad_face_emoji()
            throws Exception{

            mvc.perform(get("/api/products").param("category", "1 or 1=1"))
                    .andExpect(status().isBadRequest())
                    .andExpect(jsonPath("$.status").value(400))
                    .andExpect(jsonPath("$.message")
                            .value("Parameter invalid: Category"));
    }
    @Test
    void swagger_ui_deliberately_skips_frame_protection_because_it_is_embedded()
        throws Exception{
        mvc.perform(get("/v3/api-docs"))
                .andExpect(status().isOk())
                .andExpect(header().doesNotExist("X-Frame-Options"))
                .andExpect(header().string("X-Content-Type-Options", "nosniff"));

    }
    @Test
    void security_headers_are_exposed_to_cross_origin_javascript()
        throws Exception{
        mvc.perform(get("/api/products").
                header("Origin", "http://localhost:5500"))
                .andExpect(status().isOk())
                .andExpect(header().string("Access-Control-Expose-Headers",
                        org.hamcrest.Matchers.containsString("X-Frame-Options")));
    }

}
